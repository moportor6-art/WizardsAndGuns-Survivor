"""Leer y escribir paquetes .pck de Godot 4.3 (formato 2)."""
import struct, hashlib
CAB = '<IIIIIIQ'
def leer(ruta):
    d = open(ruta, 'rb').read()
    magic, ver, ma, mi, pa, flags, base = struct.unpack_from(CAB, d, 0)
    assert magic == 0x43504447 and ver == 2, (hex(magic), ver)
    off = struct.calcsize(CAB) + 16 * 4
    n = struct.unpack_from('<I', d, off)[0]; off += 4
    ent = {}
    for i in range(n):
        l = struct.unpack_from('<I', d, off)[0]; off += 4
        p = d[off:off + l].rstrip(b'\0').decode(); off += l
        o, s = struct.unpack_from('<QQ', d, off); off += 16
        md5 = d[off:off + 16]; off += 16
        fl = struct.unpack_from('<I', d, off)[0]; off += 4
        ent[p] = (d[base + o: base + o + s], md5, fl)
    return (ma, mi, pa, flags), ent
def escribir(ruta, motor, ent):
    ma, mi, pa, flags = motor
    rutas = sorted(ent)
    dirs = b''
    for p in rutas:
        pb = p.encode(); pad = (4 - len(pb) % 4) % 4
        dirs += struct.pack('<I', len(pb) + pad) + pb + b'\0' * pad + b'\0' * 36  # placeholder offset/size/md5/flags
    cab = struct.calcsize(CAB) + 16 * 4 + 4
    base = cab + len(dirs)
    base += (16 - base % 16) % 16
    datos = b''; tabla = b''
    for p in rutas:
        b, md5, fl = ent[p]
        pb = p.encode(); pad = (4 - len(pb) % 4) % 4
        tabla += struct.pack('<I', len(pb) + pad) + pb + b'\0' * pad + struct.pack('<QQ', len(datos), len(b)) + md5 + struct.pack('<I', fl)
        datos += b + b'\0' * ((16 - len(b) % 16) % 16)
    salida = struct.pack(CAB, 0x43504447, 2, ma, mi, pa, flags, base) + b'\0' * 64 + struct.pack('<I', len(rutas)) + tabla
    salida += b'\0' * (base - len(salida))
    open(ruta, 'wb').write(salida + datos)
