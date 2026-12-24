# Tres personajes oscuros (mercenario con casco, pasamontañas, encapuchado con lentes) atados al esqueleto del juego.
# Uso (desde la raiz del repo): blender -b -P tools/colectivo3d/negros.py -- carpeta_glb carpeta_vistas
import sys
src = open('tools/colectivo3d/colectivo.py', encoding='utf-8').read().split('\nCOL = dict(')[0]
exec(compile(src, 'colectivo.py', 'exec'))

def construir_negro(E, nombre, arm):
    global CEN
    random.seed(11)
    def H(n): return arm.matrix_world @ arm.data.bones[n].head_local
    def T(n): return arm.matrix_world @ arm.data.bones[n].tail_local
    Z = Vector((0, 0, 1))
    p = M()
    fwd = (H('ball_l') - H('foot_l')); fwd.z = 0; fwd = fwd.normalized()
    lat = Vector((fwd.y, -fwd.x, 0)) * -1
    if (H('upperarm_l') - H('upperarm_r')).dot(lat) < 0: lat = -lat
    W = (H('upperarm_l') - H('upperarm_r')).length
    top, pan, bot, glv = E['top'], E['pan'], E['bota'], E['guante']
    sk = ['d9ab8a', 'e3b898', 'cf9f80', 'ecc4a4']
    hip, cin, pec = W * .44, W * .40, W * .55
    pel, s1, s2, s3, nk = H('pelvis'), H('spine_01'), H('spine_02'), H('spine_03'), H('neck_01')
    ex3 = (lat, fwd, Z)
    capucha = E['modelo'] == 'capucha'; pasa = E['modelo'] == 'pasamontanas'; merc = E['modelo'] == 'mercenario'
    hood = capucha or pasa
    # ---- torso: chaqueta/sudadera continua, con pretina y bolsillo canguro si es sudadera
    p.hueso('pelvis')
    p.tubo([pel + Vector((0, 0, -.14)), pel + Vector((0, 0, .0))], [(hip * .8, hip * .95), (hip * 1.05, hip * 1.15)], pan, 10, .008)
    p.tubo_multi([pel + Vector((0, 0, -.06)), pel + Vector((0, 0, .08)), s1, s2, s3, nk + Vector((0, 0, -.02))],
                 [(hip * 1.1, hip * 1.25), (hip * 1.05, hip * 1.2), (cin * 1.05, cin * 1.18), (cin * 1.08, cin * 1.2), (pec * 1.1, pec * 1.22), (pec * .78, pec * .86)],
                 top, ['pelvis', 'pelvis', 'spine_01', 'spine_02', 'spine_03', 'spine_03'], 12)
    if hood:
        p.hueso('pelvis'); p.tubo([pel + Vector((0, 0, -.09)), pel + Vector((0, 0, -.03))], [(hip * 1.05, hip * 1.2), (hip * 1.07, hip * 1.22)], E['pretina'], 12, .004)   # pretina
        p.hueso('spine_01')
        p.cajao(s1 + fwd * cin * 1.15 + Vector((0, 0, -.1)), ex3, (hip * 1.5, .03, .13), E['bolsillo'], .9)                                        # bolsillo canguro
    # cuello
    p.hueso('neck_01')
    if merc or pasa:
        p.tubo([nk + Vector((0, 0, -.05)), nk + Vector((0, 0, .02)), nk + Vector((0, 0, .1))], [(.115, .125), (.105, .115), (.12, .13)], E['cuello'], 10, .006)
    else:
        p.tubo([nk + Vector((0, 0, -.05)), nk + Vector((0, 0, .0))], [(.105, .11), (.1, .105)], top, 10, .006)
    p.tubo([nk + Vector((0, 0, -.0)), H('Head') + Vector((0, 0, -.02))], [(.052, .052), (.047, .047)], sk, 8, .008)
    # ---- brazos y manos
    for l, sg in (('l', 1), ('r', -1)):
        ua, la, ha = H('upperarm_' + l), H('lowerarm_' + l), H('hand_' + l)
        p.hueso('clavicle_' + l); p.tubo([nk + lat * sg * .02, ua], [(pec * .46, pec * .46), (pec * .44, pec * .44)], top, 8, .01)
        p.tubo_multi([ua - (la - ua) * .06, ua + (la - ua) * .5, la, la + (ha - la) * .86], [(.09, .09), (.086, .086), (.078, .078), (.068, .068)], top, ['upperarm_' + l] * 2 + ['lowerarm_' + l] * 2, 10)
        p.hueso('lowerarm_' + l)
        if hood:
            p.tubo([la + (ha - la) * .8, ha - (ha - la) * .1], [(.062, .062), (.06, .06)], E['pretina'], 10, .004)                       # punos de la sudadera
            p.tubo([ha - (ha - la) * .12, ha + (ha - la) * .0], [(.045, .045), (.044, .044)], sk, 7, .006)                                  # muneca
        else:
            p.tubo([la + (ha - la) * .84, ha - (ha - la) * .02], [(.047, .047), (.045, .045)], sk, 7, .006)
            p.tubo([ha - (ha - la) * .12, ha + (ha - la) * .06], [(.058, .058), (.057, .057)], E['correa'], 8, .006)
        p.hueso('hand_' + l)
        dh = (T('hand_' + l) - ha).normalized(); largo = (T('hand_' + l) - ha).length
        elip(p, ha + dh * largo * .45, dh, largo * .75, .05, .028, glv, jit=.03)
        for k, dy in enumerate((.03, .0, -.03)):
            q0 = ha + dh * largo * .8 + fwd * dy
            p.tubo([q0, q0 + dh * largo * .55 + Vector((0, 0, -.01 * k))], [(.015, .013), (.011, .009)], glv, 5, .01)
        p.tubo([ha + dh * largo * .25 + fwd * .03 - Vector((0, 0, .015)), ha + dh * largo * .7 + fwd * .075 - Vector((0, 0, .02))], [(.017, .015), (.012, .01)], glv, 5, .01)
        if merc:
            elip(p, ua + Vector((0, 0, .075)), lat * sg, .075, .06, .015, E['correa'])                                                   # hombrera
    # ---- piernas rectas y botas
    for l, sg in (('l', 1), ('r', -1)):
        th, ca, fo, ba = H('thigh_' + l), H('calf_' + l), H('foot_' + l), H('ball_' + l)
        p.tubo_multi([th + Vector((0, 0, .03)), ca, fo + Vector((0, 0, .11))], [(.125, .125), (.1, .1), (.085, .085)], pan, ['thigh_' + l, 'thigh_' + l, 'calf_' + l], 10)
        p.hueso('calf_' + l)
        p.tubo([fo + Vector((0, 0, .17)), fo + Vector((0, 0, .0))], [(.085, .09), (.09, .1)], bot, 10, .01)
        p.hueso('foot_' + l)
        dfw = (ba - fo); dfw.z = 0; dfw = dfw.normalized()
        elip(p, (fo + ba) / 2 + Vector((0, 0, .04)) + dfw * .01, dfw, (ba - fo).length * .75 + .1, .07, .06, bot, sub=1)
        elip(p, (fo + ba) / 2 + Vector((0, 0, -.005)) + dfw * .01, dfw, (ba - fo).length * .75 + .11, .075, .022, E['suela'], sub=1)
        if merc:
            p.hueso('thigh_' + l)
            p.cajao(th + (ca - th) * .5 + lat * sg * .125, ex3, (.05, .1, .17), E['correa'], .9)                                         # bolsillos del muslo
            elip(p, ca + fwd * .08 + Vector((0, 0, .025)), Z, .09, .08, .04, E['correa'], ref=fwd)                                       # rodilleras
    # ---- equipo del mercenario: cinturon, bolsas, correa cruzada, ametralladora e insignia
    if merc:
        p.hueso('spine_01'); p.tubo([s1 + Vector((0, 0, -.1)), s1 + Vector((0, 0, -.04))], [(cin * 1.16, cin * 1.26)] * 2, E['correa'], 8, .006)
        p.cajao(pel - lat * hip * 1.2 + fwd * .03 + Vector((0, 0, .03)), ex3, (.07, .1, .13), E['correa'], .9)
        p.hueso('spine_03')
        c0 = s3 + fwd * pec * 1.1 + lat * pec * .5 + Vector((0, 0, .03))
        p.cajao(c0, ex3, (.016, .012, .08), 'f4f0e8')
        p.hueso('spine_02')
        a0 = nk - lat * pec * .5 + fwd * pec * .55 + Vector((0, 0, .02))
        a1 = pel + lat * hip * 1.0 + fwd * hip * 1.3 + Vector((0, 0, .06))
        mid = (a0 + a1) / 2 + fwd * .03
        p.tubo([a0, mid, a1], [(.022, .035)] * 3, E['correa'], 4, .006)
        g0 = pel + lat * hip * .95 + fwd * hip * 1.4 + Vector((0, 0, .06))
        p.hueso('pelvis')
        p.cajao(g0 - lat * .1, ex3, (.34, .055, .075), '3c3c42', .95)
        p.cajao(g0 - lat * .3, ex3, (.16, .026, .026), '2a2a2e', 1.0)
        p.cajao(g0 + Vector((0, 0, -.1)), ex3, (.04, .04, .14), '2a2a2e', .85)
        p.cajao(g0 - lat * .1 + Vector((0, 0, -.12)), ex3, (.05, .04, .17), '34343a', 1.0)
        p.cajao(g0 + lat * .17, ex3, (.14, .026, .04), '2a2a2e', 1.0)
    # ---- cabeza
    hd = H('Head'); hl = .3; cen = hd + Vector((0, 0, .085)); CEN = cen
    p.hueso('Head')
    p.esfera(cen + Vector((0, 0, hl * .04)), hl * .5, sk, (.86, .94, 1.0), .018, 2)                                              # craneo
    elip(p, cen + fwd * hl * .1 + Vector((0, 0, -hl * .3)), lat, hl * .34, hl * .36, hl * .3, sk[1], ref=fwd, sub=1, jit=.015)   # mandibula
    elip(p, cen + fwd * hl * .3 + Vector((0, 0, -hl * .42)), lat, hl * .17, hl * .17, hl * .13, sk[2], ref=fwd, sub=1, jit=.01)
    if not pasa:
        p.tubo([cen + fwd * hl * .4 + Vector((0, 0, hl * .1)), cen + fwd * hl * .6 + Vector((0, 0, -hl * .12))], [(hl * .05, hl * .05), (hl * .085, hl * .08)], ['d0a283', 'c99a7c'], 4, .0)   # nariz
    for sg in (-1, 1):
        p.esfera(cen + lat * sg * hl * .43 + Vector((0, 0, -hl * .02)), hl * .1, sk[1], (.5, 1, 1.2), .05, 1)                  # orejas
    if capucha or merc:
        p.tubo([cen + fwd * hl * .47 + lat * -hl * .12 + Vector((0, 0, -hl * .13)), cen + fwd * hl * .47 + lat * hl * .12 + Vector((0, 0, -hl * .13))], [(hl * .03, hl * .03)] * 2, 'b5786a', 4, .0)   # labios
    if capucha:
        # lentes oscuros, cejas y capucha con cordones
        for sg in (-1, 1):
            c1 = cen + fwd * hl * .43 + lat * sg * hl * .2 + Vector((0, 0, hl * .07))
            p.tubo([c1 - fwd * .004, c1 + fwd * .014], [(hl * .2, hl * .125), (hl * .2, hl * .125)], '101114', 8, .0)
            p.tubo([c1 - fwd * .008, c1 + fwd * .004], [(hl * .225, hl * .15), (hl * .225, hl * .15)], '1c1c20', 8, .0)
            p.cajao(cen + fwd * hl * .38 + lat * sg * hl * .2 + Vector((0, 0, hl * .27)), ex3, (hl * .22, .012, hl * .03), '3a261c')
        p.cajao(cen + fwd * hl * .44 + Vector((0, 0, hl * .09)), ex3, (hl * .1, .012, hl * .035), '1c1c20')
        p.hueso('neck_01')
        p.esfera(cen + Vector((0, 0, hl * .1)) - fwd * hl * .3, hl * .64, top, (1.0, 1.0, 1.08), .03, 1)                          # capucha (casquete)
        arco = [cen + fwd * hl * .1 + lat * math.cos(math.radians(a_)) * hl * .6 + Vector((0, 0, math.sin(math.radians(a_)) * hl * .62 + hl * .02)) for a_ in range(-30, 211, 30)]
        p.tubo(arco, [(hl * .07, hl * .07)] * len(arco), top, 6, .01)                                                              # borde de la capucha alrededor de la cara
        p.tubo([nk + Vector((0, 0, -.03)), nk + Vector((0, 0, .06)) - fwd * hl * .15], [(.13, .14), (.12, .13)], top, 10, .006)   # cuello de la capucha
        for sg in (-1, 1):
            p.tubo([nk + Vector((0, 0, .04)) + lat * sg * .05 + fwd * pec * 1.0, s2 + fwd * cin * 1.15 + lat * sg * .05 + Vector((0, 0, .02))], [(.009, .009)] * 2, 'b9b9c4', 4, .0)   # cordones
    elif pasa:
        # pasamontañas: cubre todo salvo una rendija con los ojos
        p.esfera(cen + Vector((0, 0, hl * .04)), hl * .545, top, (.9, .98, 1.04), .02, 2)
        elip(p, cen + fwd * hl * .1 + Vector((0, 0, -hl * .3)), lat, hl * .37, hl * .39, hl * .33, top, ref=fwd, sub=1, jit=.012)
        elip(p, cen + fwd * hl * .3 + Vector((0, 0, -hl * .42)), lat, hl * .18, hl * .18, hl * .14, top, ref=fwd, sub=1, jit=.01)
        p.cajao(cen + fwd * hl * .46 + Vector((0, 0, hl * .1)), ex3, (hl * .5, .014, hl * .1), sk[0])
        for sg in (-1, 1):
            p.cajao(cen + fwd * hl * .452 + lat * sg * hl * .12 + Vector((0, 0, hl * .1)), ex3, (hl * .1, .012, hl * .045), '1b1512')
            p.cajao(cen + fwd * hl * .452 + lat * sg * hl * .12 + Vector((0, 0, hl * .16)), ex3, (hl * .14, .012, hl * .025), '2b1d14')
        p.cajao(cen + fwd * hl * .5 + Vector((0, 0, -hl * .06)), ex3, (hl * .16, hl * .1, hl * .26), top, .5)            # nariz tapado
    elif merc:
        # casco, lentes envolventes y mascara facial
        p.esfera(cen + Vector((0, 0, hl * .2)), hl * .6, E['casco'], (1.0, 1.04, .9), .03, 1)
        p.tubo([cen + Vector((0, 0, hl * .12)), cen + Vector((0, 0, hl * .16))], [(hl * .6, hl * .62), (hl * .62, hl * .64)], E['casco2'], 12, .004)
        p.tubo([cen + fwd * hl * .38 + Vector((0, 0, hl * .06)), cen + fwd * hl * .5 + Vector((0, 0, hl * .06))], [(hl * .5, hl * .16), (hl * .49, hl * .15)], '1c1c20', 10, .0)
        p.tubo([cen + fwd * hl * .5 + Vector((0, 0, hl * .06)), cen + fwd * hl * .515 + Vector((0, 0, hl * .06))], [(hl * .44, hl * .125), (hl * .44, hl * .125)], '3b3b44', 10, .0)
        elip(p, cen + fwd * hl * .3 + Vector((0, 0, -hl * .3)), lat, hl * .34, hl * .26, hl * .22, E['mascara'], ref=fwd, sub=1, jit=.02)   # mascara facial
    p.cerrar()
    return p

construir_colectivo = construir
def construir(E, nombre, arm):
    return construir_colectivo(E, nombre, arm) if E.get('modelo') == 'colectivo' else construir_negro(E, nombre, arm)

MERC = dict(modelo='mercenario', top=['34343a', '2b2b31', '3d3d45'], pan=['26262b', '2e2e34'], bota='26262b', guante='2a2a2e', suela='18181b',
            correa='3a3a40', cuello=['2e2e34', '3a3a40'], casco=['5d5d66', '4a4a52', '6c6c76'], casco2='3a3a42', mascara=['3a3a42', '2b2b31'])
CAP = dict(modelo='pasamontanas', top=['3a3a4e', '2f2f40', '45455a'], pan=['2c2c3a', '363648'], bota='35354a', guante='3a3a4e', suela='1c1c28',
           pretina='2a2a3a', bolsillo=['3f3f55', '4a4a60'], cuello=['3a3a4e', '2f2f40'], correa='2a2a3a')
HOOD = dict(CAP, modelo='capucha')
guardar('mercenario', MERC)
guardar('pasamontanas', CAP)
guardar('encapuchado', HOOD)
