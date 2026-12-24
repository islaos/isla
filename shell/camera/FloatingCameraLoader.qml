// Holds the floating camera's window only while it is open, so a closed one costs nothing and the camera's light goes off.
import Quickshell
import qs.services.camera

LazyLoader {
    active: FloatingCamera.open

    CameraWindow {}
}
