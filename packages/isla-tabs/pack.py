# Packs the Isla Tabs extension at build time: the folder to load by hand, and the signed .crx and update.xml Chrome's policy installs.
"""pack.py SOURCE OUT ID: writes OUT/extension, OUT/isla-tabs.crx and OUT/update.xml."""

import base64
import hashlib
import io
import json
import pathlib
import struct
import sys
import zipfile

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec

# The key only gives the extension a stable id, the same from every build. It
# is public on purpose and vouches for nothing: Chrome takes the .crx because
# a policy written by root names the file.
SEED = b"isla-tabs"
UPDATE = """<?xml version="1.0" encoding="UTF-8"?>
<gupdate xmlns="http://www.google.com/update2/response" protocol="2.0">
  <app appid="{id}">
    <updatecheck codebase="file://{crx}" version="{version}"/>
  </app>
</gupdate>
"""


def field(number, data):
    """A length-delimited protobuf field."""
    return varint(number << 3 | 2) + varint(len(data)) + data


def varint(value):
    out = bytearray()
    while value > 0x7F:
        out.append(value & 0x7F | 0x80)
        value >>= 7
    return bytes([*out, value])


def signing_key():
    return ec.derive_private_key(int.from_bytes(hashlib.sha256(SEED).digest()), ec.SECP256R1())


def public_der(key):
    return key.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)


def extension_id(der):
    return hashlib.sha256(der).hexdigest()[:32].translate(str.maketrans("0123456789abcdef", "abcdefghijklmnop"))


def zipped(files):
    out = io.BytesIO()
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as archive:
        for name, data in sorted(files.items()):
            archive.writestr(zipfile.ZipInfo(name), data)
    return out.getvalue()


def crx(key, archive):
    """A CRX3 file: the header with one ECDSA proof, then the zip."""
    der = public_der(key)
    signed = field(1, hashlib.sha256(der).digest()[:16])
    payload = b"CRX3 SignedData\x00" + struct.pack("<I", len(signed)) + signed + archive
    signature = key.sign(payload, ec.ECDSA(hashes.SHA256(), deterministic_signing=True))
    header = field(3, field(1, der) + field(2, signature)) + field(10000, signed)
    return b"Cr24" + struct.pack("<II", 3, len(header)) + header + archive


def main(source, out, expected):
    key = signing_key()
    der = public_der(key)
    if extension_id(der) != expected:
        sys.exit(f"the extension's id is {extension_id(der)}, not {expected}")
    files = {path.name: path.read_bytes() for path in pathlib.Path(source).iterdir()}
    manifest = json.loads(files["manifest.json"])
    manifest["key"] = base64.b64encode(der).decode()
    files["manifest.json"] = json.dumps(manifest, indent=2).encode()

    out = pathlib.Path(out)
    (out / "extension").mkdir(parents=True)
    for name, data in files.items():
        (out / "extension" / name).write_bytes(data)
    (out / "isla-tabs.crx").write_bytes(crx(key, zipped(files)))
    update = UPDATE.format(id=expected, crx=out / "isla-tabs.crx", version=manifest["version"])
    (out / "update.xml").write_text(update)


if __name__ == "__main__":
    main(*sys.argv[1:])
