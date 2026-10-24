// InkMesh: antialiased stroke geometry, polylines with miter joins and round caps as triangles with a one pixel fringe, in premultiplied vertex colours.
#pragma once

#include <QtCore/qpoint.h>
#include <QtGui/qcolor.h>
#include <QtQuick/qsggeometry.h>

#include <vector>

// Builds one stroke's triangles on the CPU, once per input event, for a
// QSGGeometryNode with QSGVertexColorMaterial (ColoredPoint2D vertices,
// 32 bit indices). Every polyline is one strip across its width: an outer
// fringe fading to nothing over `aa` (one device pixel), the core, the
// other fringe. Joins are miters, so a translucent stroke never overlaps
// itself at a gentle bend; ends are half discs that meet the strip edge
// to edge.
class InkMesh
{
public:
    InkMesh(const QColor &color, float halfWidth, float aa);

    void polyline(const std::vector<QPointF> &points, bool closed, bool caps);
    // A piece of a longer open path, `before` and `after` its neighbours
    // (or null at the path's ends), with a cap at either end on request.
    void strip(const std::vector<QPointF> &points, bool closed, bool capStart, bool capEnd, const QPointF *before,
               const QPointF *after);
    void dot(QPointF center);
    // Allocates `geometry` to this mesh's size and copies it in.
    void fill(QSGGeometry *geometry) const;

private:
    struct Vec
    {
        float x;
        float y;
    };

    quint32 vertex(Vec p, float alpha);
    void quad(quint32 a, quint32 b, quint32 c, quint32 d);
    void fan(Vec center, float from, float sweep);
    std::vector<Vec> offsets(const std::vector<Vec> &points, bool closed) const;

    QColor m_color;
    float m_outer;
    float m_core;
    float m_coreAlpha;
    std::vector<QSGGeometry::ColoredPoint2D> m_vertices;
    std::vector<quint32> m_indices;
};
