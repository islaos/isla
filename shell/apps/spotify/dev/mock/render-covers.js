// Renders the mock's generated covers (assets/js/covers.js) to the PNGs in covers/ (node).
//
// Usage: node render-covers.js [mock folder]   (default ~/isla-mocks/spotify-final)
// Runs the mock's covers.js and data.js in a fake window, writes every cover the
// catalog serves (albums, artists, the show, liked songs, playlist mosaics) as an
// SVG, and converts it with ImageMagick (librsvg) to <name>-300.png plus a
// <name>-64.png downscale, the two sizes Spotify's images arrays carry here.
// Playlists with four or more albums get Spotify's 2x2 mosaic of their covers.
"use strict";

const fs = require("fs");
const os = require("os");
const path = require("path");
const vm = require("vm");
const { execFileSync } = require("child_process");

const mockDir = process.argv[2] || `${process.env.HOME}/isla-mocks/spotify-final`;
const outDir = path.join(__dirname, "covers");

function loadData() {
    const window = {};
    const context = vm.createContext({ window, encodeURIComponent, Math, Map, Set, Object, Array, String, JSON });
    for (const file of ["covers.js", "data.js"])
        vm.runInContext(fs.readFileSync(path.join(mockDir, "assets/js", file), "utf8"), context, { filename: file });
    return window.DATA;
}

function svgOf(dataUri) {
    return decodeURIComponent(dataUri.slice(dataUri.indexOf(",") + 1));
}

function magick(args) {
    execFileSync("magick", args, { stdio: ["ignore", "ignore", "inherit"] });
}

// Writes <name>-300.png from an SVG data URI and the 64 px downscale.
function render(tmp, name, dataUri) {
    const svg = path.join(tmp, name + ".svg");
    fs.writeFileSync(svg, svgOf(dataUri));
    const big = path.join(outDir, name + "-300.png");
    magick(["-background", "none", svg, "-resize", "300x300!", "-strip", big]);
    magick([big, "-resize", "64x64", "-strip", path.join(outDir, name + "-64.png")]);
}

// Spotify's playlist mosaic: the first four distinct album covers in a 2x2 grid.
function mosaic(name, albumIds) {
    const tiles = albumIds.map((id) => path.join(outDir, "album-" + id + "-300.png"));
    const big = path.join(outDir, name + "-300.png");
    magick([...tiles, "-resize", "150x150!", "-background", "none", "(", "-clone", "0,1", "+append", ")", "(", "-clone", "2,3", "+append", ")", "-delete", "0-3", "-append", "-strip", big]);
    magick([big, "-resize", "64x64", "-strip", path.join(outDir, name + "-64.png")]);
}

function main() {
    const D = loadData();
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "isla-covers-"));
    fs.mkdirSync(outDir, { recursive: true });
    for (const a of Object.values(D.ALBUMS))
        render(tmp, "album-" + a.id, a.image);
    for (const a of Object.values(D.ARTISTS))
        render(tmp, "artist-" + a.id, a.image);
    render(tmp, "show-" + D.SHOW.id, D.SHOW.image);
    render(tmp, "liked", D.LIKED_COVER);
    for (const p of D.PLAYLISTS) {
        const albums = [...new Set(p.tracks.map((t) => t.album.id))];
        if (albums.length >= 4)
            mosaic("playlist-" + p.id, albums.slice(0, 4));
    }
    fs.rmSync(tmp, { recursive: true, force: true });
    console.log("covers written to " + outDir);
}

main();
