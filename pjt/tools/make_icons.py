"""Generates the pixel-art app icon + splash art (pure Python, no dependencies)."""
import struct, zlib, os

INK=(27,27,47,255); BROWN=(156,107,63,255); TAN=(212,150,80,255); YEL=(255,217,61,255)
GREEN=(46,173,91,255); WHITE=(255,255,255,255); BG=(59,47,107,255); CLEAR=(0,0,0,0)

art = {}  # (x,y) -> color on a 32x32 grid
def rect(x0,y0,x1,y1,c):
    for y in range(y0,y1):
        for x in range(x0,x1):
            art[(x,y)] = c
# briefcase handle
rect(12,8,20,9,INK); rect(12,8,14,12,INK); rect(18,8,20,12,INK)
# body
rect(6,11,26,24,INK); rect(7,12,25,23,BROWN); rect(7,12,25,15,TAN); rect(7,17,25,18,INK)
# clasp
rect(13,15,19,21,INK); rect(14,16,18,20,YEL)
# green check badge
rect(19,18,29,28,INK); rect(20,19,28,27,GREEN)
for (x,y) in [(22,23),(23,24),(24,23),(25,22),(26,21),(22,22),(23,23),(24,22),(25,21)]:
    art[(x,y)] = WHITE

xs=[p[0] for p in art]; ys=[p[1] for p in art]
bx0,bx1,by0,by1=min(xs),max(xs)+1,min(ys),max(ys)+1

def write_png(path, size, cell, bg):
    W=size
    ox=(W-(bx1-bx0)*cell)//2 - bx0*cell
    oy=(W-(by1-by0)*cell)//2 - by0*cell
    rows=[]
    for py in range(W):
        row=bytearray()
        gy=(py-oy)//cell
        for px in range(W):
            gx=(px-ox)//cell
            c=art.get((gx,gy), bg)
            row+=bytes(c)
        rows.append(b'\x00'+bytes(row))
    raw=b''.join(rows)
    def chunk(t,d):
        c=struct.pack('>I',len(d))+t+d
        return c+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
    png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,W,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b'')
    open(path,'wb').write(png)

here=os.path.dirname(os.path.abspath(__file__))
out=os.path.join(here,'..','assets','icon')
os.makedirs(out,exist_ok=True)
write_png(os.path.join(out,'icon.png'),1024,32,BG)      # full icon
write_png(os.path.join(out,'icon_fg.png'),1024,24,CLEAR)  # adaptive foreground / splash (safe zone)
print('icons written')
