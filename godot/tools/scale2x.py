"""Scale2x (EPX): doubles pixel art while keeping it pixel art - diagonals get a clean 1-px step, no new colours."""
import numpy as np
def scale2x(a):
    """a: HxWx4 uint8 -> 2Hx2Wx4"""
    H, W = a.shape[:2]
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode="edge")
    E = p[1:-1, 1:-1]; B = p[:-2, 1:-1]; D = p[1:-1, :-2]; F = p[1:-1, 2:]; Hh = p[2:, 1:-1]
    eq = lambda x, y: (x == y).all(-1)
    c1 = eq(B, D) & ~eq(B, F) & ~eq(D, Hh)
    c2 = eq(B, F) & ~eq(B, D) & ~eq(F, Hh)
    c3 = eq(D, Hh) & ~eq(B, D) & ~eq(Hh, F)
    c4 = eq(Hh, F) & ~eq(D, Hh) & ~eq(B, F)
    out = np.zeros((H * 2, W * 2, 4), np.uint8)
    out[0::2, 0::2] = np.where(c1[..., None], D, E)
    out[0::2, 1::2] = np.where(c2[..., None], F, E)
    out[1::2, 0::2] = np.where(c3[..., None], D, E)
    out[1::2, 1::2] = np.where(c4[..., None], F, E)
    return out
