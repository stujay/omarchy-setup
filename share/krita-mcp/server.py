#!/usr/bin/env python3
"""MCP (stdio) server for the Krita helper plugin. Standard library only."""
import base64, json, os, socket, sys, tempfile

SOCKET = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or
                      ("/run/user/%d" % os.getuid() if os.path.isdir("/run/user/%d" % os.getuid())
                       else tempfile.gettempdir()), "krita-mcp.sock")

SHAPES = {"type": "array", "items": {"type": "object"}, "description":
          'Shapes in picture pixels. {"type":"ellipse","x","y","rx","ry"} | {"type":"rect","x","y","w","h"} | '
          '{"type":"line"|"polygon","points":[[x,y],...]} with optional "fill","stroke" (#rrggbb), "width", "opacity". '
          '{"type":"copy","from":"layer name","rect":[x,y,w,h],"to":[cx,cy],"angle":deg,"scale":1} stamps a moved or '
          'turned copy of part of an existing layer (the original is not changed).'}

def tool(name, desc, props=None, required=()):
    return {"name": name, "description": desc,
            "inputSchema": {"type": "object", "properties": props or {}, "required": list(required)}}

S, I = {"type": "string"}, {"type": "integer"}
TOOLS = [
    tool("status", "List open pictures and their layers."),
    tool("look", "See the open picture as an image. Look before drawing and after.", {"max_side": I}),
    tool("add_layer", 'Add a new layer (named "Robot: <name>"). "below" puts it under a named layer, '
         "e.g. under the line art so colours sit behind the lines.", {"name": S, "below": S}, ["name"]),
    tool("draw", 'Draw shapes on a "Robot: " layer. People\'s layers cannot be drawn on.',
         {"layer": S, "shapes": SHAPES}, ["layer", "shapes"]),
    tool("animate", "Make a new animated layer from 2-48 frames (each frame is a list of shapes) and save a GIF preview.",
         {"name": S, "fps": I, "frames": {"type": "array", "items": SHAPES}}, ["frames"]),
    tool("save_copy", "Save a copy to Pictures/robot-copies. Never overwrites the original.",
         {"format": {"type": "string", "enum": ["kra", "png"]}}),
    tool("open_picture", "Open a picture from the Pictures folder in Krita.", {"path": S}, ["path"]),
    tool("new_picture", "Create a new blank picture.", {"name": S, "width": I, "height": I}),
]

def ask(command, args):
    with socket.socket(socket.AF_UNIX) as c:
        c.settimeout(180)
        try:
            c.connect(SOCKET)
        except OSError:
            return {"ok": False, "error": "Krita is not open, or its 'Agent helper' plugin is off. Ask the person to open Krita."}
        c.sendall((json.dumps({"command": command, "args": args}) + "\n").encode())
        data = b""
        while not data.endswith(b"\n"):
            chunk = c.recv(65536)
            if not chunk:
                break
            data += chunk
    return json.loads(data) if data else {"ok": False, "error": "Krita closed the connection."}

def handle(method, params):
    if method == "initialize":
        return {"protocolVersion": params.get("protocolVersion", "2025-06-18"), "capabilities": {"tools": {}},
                "serverInfo": {"name": "krita", "version": "1.0"},
                "instructions": "Work with the person in their open Krita picture. Their layers are theirs: "
                                "you can only add and draw on 'Robot:' layers. Look first, and change only what they ask for."}
    if method == "tools/list":
        return {"tools": TOOLS}
    if method == "tools/call":
        name, args = params.get("name"), params.get("arguments") or {}
        if name not in {t["name"] for t in TOOLS}:
            return {"isError": True, "content": [{"type": "text", "text": "Unknown tool"}]}
        r = ask(name, args)
        if not r["ok"]:
            return {"isError": True, "content": [{"type": "text", "text": r["error"]}]}
        content = [{"type": "text", "text": json.dumps(r["result"])}]
        if name == "look":
            with open(r["result"]["image"], "rb") as f:
                content.append({"type": "image", "mimeType": "image/png", "data": base64.b64encode(f.read()).decode()})
        return {"content": content}
    if method == "ping":
        return {}
    raise KeyError(method)

for line in sys.stdin:
    try:
        msg = json.loads(line)
    except ValueError:
        continue
    if "id" not in msg or "method" not in msg:
        continue
    try:
        out = {"jsonrpc": "2.0", "id": msg["id"], "result": handle(msg["method"], msg.get("params") or {})}
    except Exception as e:
        out = {"jsonrpc": "2.0", "id": msg["id"], "error": {"code": -32601 if isinstance(e, KeyError) else -32603, "message": str(e)}}
    print(json.dumps(out), flush=True)
