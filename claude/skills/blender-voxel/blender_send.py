#!/usr/bin/env python3
"""Run a Python file inside the OPEN Blender window via Blender's MCP add-on socket (localhost:9876).
Usage: blender_send.py script.py   -> prints the add-on's JSON reply (status, result, stdout/errors).
Protocol: null-byte-delimited JSON {"type": "execute", "code": ..., "strict_json": false}."""
import json, socket, sys
code = open(sys.argv[1]).read()
s = socket.create_connection(('localhost', 9876), timeout=300)
s.sendall(json.dumps({'type': 'execute', 'code': code, 'strict_json': False}).encode() + b'\0')
buf = b''
while not buf.endswith(b'\0'):
    chunk = s.recv(65536)
    if not chunk:
        break
    buf += chunk
print(buf.rstrip(b'\0').decode())
