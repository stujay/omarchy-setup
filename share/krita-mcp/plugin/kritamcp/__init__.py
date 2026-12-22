"""Local helper for AI agents. Listens on a private socket only (no network).
It can look, add "Robot: " layers, animate them and save copies.
It has no way to delete anything or to paint on a layer a person made."""
import json, os, shutil, subprocess, tempfile, time, uuid

from krita import Krita, Extension
try:
    from PyQt6.QtCore import Qt, QByteArray, QPointF, QRectF
    from PyQt6.QtGui import QImage, QPainter, QPen, QColor, QPolygonF
    from PyQt6.QtNetwork import QLocalServer
except ImportError:
    from PyQt5.QtCore import Qt, QByteArray, QPointF, QRectF
    from PyQt5.QtGui import QImage, QPainter, QPen, QColor, QPolygonF
    from PyQt5.QtNetwork import QLocalServer

PREFIX = "Robot: "
RUN = os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()
SOCKET = os.path.join(RUN, "krita-mcp.sock")
PICTURES = os.path.realpath(os.path.expanduser("~/Pictures"))
COPIES = os.path.join(PICTURES, "robot-copies")
FMT = QImage.Format.Format_ARGB32  # same byte order as Krita RGBA/U8


def document():
    doc = Krita.instance().activeDocument()
    if doc is None:
        raise ValueError("No picture is open in Krita.")
    return doc


def rgba8(doc):
    if doc.colorModel() != "RGBA" or doc.colorDepth() != "U8":
        raise ValueError("Only 8-bit RGB pictures are supported.")


def walk(node):
    for child in node.childNodes():
        yield child
        yield from walk(child)


def find(doc, name):
    for node in walk(doc.rootNode()):
        if node.name() == name:
            return node
    raise ValueError("No layer called %r." % name)


def blank(w, h):
    img = QImage(w, h, FMT)
    img.fill(0)
    return img


def read(node, w, h):
    data = bytes(node.pixelData(0, 0, w, h))
    return QImage(data, w, h, w * 4, FMT).copy()


def write(node, img):
    ptr = img.constBits()
    ptr.setsize(img.sizeInBytes())
    node.setPixelData(QByteArray(bytes(ptr)), 0, 0, img.width(), img.height())


def draw(doc, img, shapes):
    p = QPainter(img)
    p.setRenderHint(QPainter.RenderHint.Antialiasing)
    p.setRenderHint(QPainter.RenderHint.SmoothPixmapTransform)
    try:
        for s in shapes:
            p.save()
            p.setOpacity(float(s.get("opacity", 1)))
            kind = s["type"]
            if kind == "copy":  # a moved or turned copy of part of any layer (read only)
                x, y, w, h = s["rect"]
                piece = read(find(doc, s["from"]), doc.width(), doc.height()).copy(x, y, w, h)
                cx, cy = s.get("to", [x + w / 2, y + h / 2])
                p.translate(cx, cy)
                p.rotate(float(s.get("angle", 0)))
                p.scale(float(s.get("scale", 1)), float(s.get("scale", 1)))
                p.drawImage(QPointF(-w / 2, -h / 2), piece)
                p.restore()
                continue
            fill = s.get("fill")
            stroke = s.get("stroke")
            p.setBrush(QColor(fill) if fill else Qt.BrushStyle.NoBrush)
            if stroke or not fill:
                pen = QPen(QColor(stroke or "#000000"), float(s.get("width", 4)))
                pen.setCapStyle(Qt.PenCapStyle.RoundCap)
                pen.setJoinStyle(Qt.PenJoinStyle.RoundJoin)
                p.setPen(pen)
            else:
                p.setPen(Qt.PenStyle.NoPen)
            if kind == "ellipse":
                p.drawEllipse(QPointF(s["x"], s["y"]), s["rx"], s.get("ry", s["rx"]))
            elif kind == "rect":
                p.drawRect(QRectF(s["x"], s["y"], s["w"], s["h"]))
            elif kind in ("line", "polygon"):
                pts = QPolygonF([QPointF(a, b) for a, b in s["points"]])
                (p.drawPolygon if kind == "polygon" else p.drawPolyline)(pts)
            else:
                raise ValueError("Unknown shape type %r." % kind)
            p.restore()
    finally:
        p.end()


def add_node(doc, name, below=None):
    active = doc.activeNode()
    node = doc.createNode(PREFIX + name, "paintlayer")
    root = doc.rootNode()
    if below:
        kids = root.childNodes()
        names = [k.name() for k in kids]
        if below not in names:
            raise ValueError("No top-level layer called %r." % below)
        i = names.index(below)
        if i == 0:  # beneath the bottom layer
            root.setChildNodes([node] + kids)
        else:
            root.addChildNode(node, kids[i - 1])
    else:
        root.addChildNode(node, None)
    if active is not None:
        doc.setActiveNode(active)  # leave her brush where it was
    return node


def cmd_status(a):
    docs = []
    current = Krita.instance().activeDocument()
    for d in Krita.instance().documents():
        docs.append({
            "name": d.name(), "file": d.fileName(), "width": d.width(), "height": d.height(),
            "active": current is not None and d.fileName() == current.fileName(),
            "layers_bottom_to_top": [{"name": n.name(), "type": n.type(), "visible": n.visible(),
                                      "locked": n.locked(), "robot": n.name().startswith(PREFIX)}
                                     for n in walk(d.rootNode())]})
    return {"documents": docs}


def cmd_look(a):
    doc = document()
    doc.refreshProjection()
    img = doc.projection(0, 0, doc.width(), doc.height())
    side = max(200, min(int(a.get("max_side", 1200)), 2000))
    img = img.scaled(side, side, Qt.AspectRatioMode.KeepAspectRatio,
                     Qt.TransformationMode.SmoothTransformation)
    path = os.path.join(RUN, "krita-mcp-look.png")
    img.save(path, "PNG")
    return {"image": path, "picture_size": [doc.width(), doc.height()],
            "shown_size": [img.width(), img.height()]}


def cmd_add_layer(a):
    doc = document()
    node = add_node(doc, a["name"], a.get("below"))
    doc.refreshProjection()
    return {"layer": node.name()}


def cmd_draw(a):
    doc = document()
    rgba8(doc)
    if not a["layer"].startswith(PREFIX):
        raise ValueError("I only draw on layers whose name starts with %r. Add one first." % PREFIX)
    node = find(doc, a["layer"])
    if node.animated():
        raise ValueError("That layer is animated; add a new one.")
    img = read(node, doc.width(), doc.height())
    draw(doc, img, a["shapes"])
    write(node, img)
    doc.refreshProjection()
    return {"layer": node.name(), "shapes": len(a["shapes"])}


def cmd_animate(a):
    doc = document()
    rgba8(doc)
    frames = a["frames"]
    if not 2 <= len(frames) <= 48:
        raise ValueError("Give between 2 and 48 frames.")
    fps = max(1, min(int(a.get("fps", 8)), 30))
    doc.refreshProjection()
    still = doc.projection(0, 0, doc.width(), doc.height()).convertToFormat(FMT)
    work = tempfile.mkdtemp(prefix="krita-mcp-")
    files, preview = [], []
    for i, shapes in enumerate(frames):
        img = blank(doc.width(), doc.height())
        draw(doc, img, shapes)
        files.append(os.path.join(work, "frame%03d.png" % i))
        img.save(files[-1], "PNG")
        shot = still.copy()
        p = QPainter(shot)
        p.drawImage(0, 0, img)
        p.end()
        preview.append(os.path.join(work, "gif%03d.png" % i))
        shot.scaledToHeight(min(1000, shot.height()), Qt.TransformationMode.SmoothTransformation).save(preview[-1], "PNG")
    before = [n.uniqueId() for n in walk(doc.rootNode())]
    active = doc.activeNode()
    if not doc.importAnimation(files, 0, 1):
        raise ValueError("Krita could not import the frames.")
    name = PREFIX + a.get("name", "animation")
    for node in walk(doc.rootNode()):
        if node.uniqueId() not in before:
            node.setName(name)
    doc.setFramesPerSecond(fps)
    doc.setFullClipRangeStartTime(0)
    doc.setFullClipRangeEndTime(len(frames) - 1)
    if active is not None:
        doc.setActiveNode(active)
    gif = None
    if shutil.which("ffmpeg"):
        os.makedirs(COPIES, exist_ok=True)
        gif = os.path.join(COPIES, "animation-%s-%s.gif" % (time.strftime("%Y%m%d-%H%M%S"), uuid.uuid4().hex[:4]))
        subprocess.run(["ffmpeg", "-loglevel", "error", "-n", "-framerate", str(fps),
                        "-i", os.path.join(work, "gif%03d.png"),
                        "-vf", "split[a][b];[a]palettegen[p];[b][p]paletteuse", "-loop", "0", gif],
                       check=True, timeout=90)
    shutil.rmtree(work, ignore_errors=True)
    return {"layer": name, "frames": len(frames), "fps": fps, "gif": gif}


def cmd_save_copy(a):
    doc = document()
    os.makedirs(COPIES, exist_ok=True)
    stem = os.path.splitext(os.path.basename(doc.fileName() or "picture"))[0]
    ext = "png" if a.get("format") == "png" else "kra"
    path = os.path.join(COPIES, "%s-%s-%s.%s" % (stem, time.strftime("%Y%m%d-%H%M%S"), uuid.uuid4().hex[:4], ext))
    old = doc.batchmode()
    doc.setBatchmode(True)
    try:
        doc.refreshProjection()
        if ext == "png":
            doc.projection(0, 0, doc.width(), doc.height()).save(path, "PNG")
        elif not doc.saveCopy(path):
            raise ValueError("Krita could not save the copy.")
    finally:
        doc.setBatchmode(old)
    return {"saved": path}


def show(doc):
    window = Krita.instance().activeWindow()
    if window is None:
        raise ValueError("Krita has no window yet.")
    window.addView(doc)
    Krita.instance().setActiveDocument(doc)


def cmd_open(a):
    path = os.path.realpath(os.path.expanduser(a["path"]))
    if not path.startswith(PICTURES + os.sep) or not os.path.isfile(path):
        raise ValueError("I can only open files inside the Pictures folder.")
    doc = Krita.instance().openDocument(path)
    if doc is None:
        raise ValueError("Krita could not open it.")
    show(doc)
    return {"opened": path}


def cmd_new(a):
    w, h = int(a.get("width", 2000)), int(a.get("height", 2000))
    if not (16 <= w <= 6000 and 16 <= h <= 6000):
        raise ValueError("Size must be between 16 and 6000.")
    doc = Krita.instance().createDocument(w, h, a.get("name", "new picture"), "RGBA", "U8", "", 300.0)
    show(doc)
    return {"created": doc.name(), "width": w, "height": h}


COMMANDS = {"status": cmd_status, "look": cmd_look, "add_layer": cmd_add_layer, "draw": cmd_draw,
            "animate": cmd_animate, "save_copy": cmd_save_copy, "open_picture": cmd_open,
            "new_picture": cmd_new}


class KritaMcp(Extension):
    def __init__(self, parent):
        super().__init__(parent)
        self.server = None

    def setup(self):
        QLocalServer.removeServer(SOCKET)
        self.server = QLocalServer()
        self.server.setSocketOptions(QLocalServer.SocketOption.UserAccessOption)
        self.server.newConnection.connect(self.accept)
        self.server.listen(SOCKET)

    def createActions(self, window):
        pass

    def accept(self):
        conn = self.server.nextPendingConnection()
        buf = bytearray()

        def ready():
            buf.extend(bytes(conn.readAll()))
            if b"\n" not in buf:
                if len(buf) > 2_000_000:
                    conn.abort()
                return
            try:
                req = json.loads(bytes(buf.split(b"\n", 1)[0]))
                reply = {"ok": True, "result": COMMANDS[req["command"]](req.get("args") or {})}
            except Exception as e:
                reply = {"ok": False, "error": "%s: %s" % (type(e).__name__, e)}
            buf.clear()
            conn.write((json.dumps(reply) + "\n").encode())
            conn.flush()
            conn.disconnectFromServer()

        conn.readyRead.connect(ready)
        conn.disconnected.connect(conn.deleteLater)


Krita.instance().addExtension(KritaMcp(Krita.instance()))
