# Cinco personajes mas (estudiante, estudiante mujer, miliciana, miliciano, soldado de boina roja) atados al esqueleto del juego.
# Uso (desde la raiz del repo): blender -b -P tools/colectivo3d/civiles.py -- carpeta_glb carpeta_vistas
import sys
src = open('tools/colectivo3d/colectivo.py', encoding='utf-8').read().split('\nCOL = dict(')[0]
ESCALA = 1.14
RADIO = .86
exec(compile(src, 'colectivo.py', 'exec'))

def construir_civil(E, nombre, arm):
    global CEN
    random.seed(5)
    def H(n): return arm.matrix_world @ arm.data.bones[n].head_local
    def T(n): return arm.matrix_world @ arm.data.bones[n].tail_local
    Z = Vector((0, 0, 1))
    p = M()
    fwd = (H('ball_l') - H('foot_l')); fwd.z = 0; fwd = fwd.normalized()
    lat = Vector((fwd.y, -fwd.x, 0)) * -1
    if (H('upperarm_l') - H('upperarm_r')).dot(lat) < 0: lat = -lat
    W = (H('upperarm_l') - H('upperarm_r')).length
    mo = E['modelo']
    top, pan, bot, sk = E['top'], E['pan'], E['bota'], E['sk']
    hip, cin, pec = W * .42, W * .41, W * .47
    if mo != 'estudiante_m': pec = cin * 1.02
    if mo == 'estudiante_m': hip *= .98; cin *= .9; pec *= .93
    pel, s1, s2, s3, nk = H('pelvis'), H('spine_01'), H('spine_02'), H('spine_03'), H('neck_01')
    ex3 = (lat, fwd, Z)
    mili = mo in ('miliciana', 'miliciano'); sold = mo == 'soldado'; est = mo.startswith('estudiante')
    larga = mili or sold
    # ---- pantalon y torso
    p.hueso('pelvis')
    p.tubo([pel + Vector((0, 0, -.14)), pel + Vector((0, 0, .0))], [(hip * .8, hip * .95), (hip * 1.05, hip * 1.15)], pan, 10, .008)
    base = -.1 if larga else .0
    p.tubo_multi([pel + Vector((0, 0, base)), pel + Vector((0, 0, .08)), s1, s2, s3, nk + Vector((0, 0, -.02))],
                 [(hip * 1.14, hip * 1.28), (hip * 1.06, hip * 1.2), (cin * 1.05, cin * 1.18), (cin * 1.08, cin * 1.2), (pec * 1.1, pec * 1.22), (pec * .78, pec * .86)],
                 top, ['pelvis', 'pelvis', 'spine_01', 'spine_02', 'spine_03', 'spine_03'], 12)
    # ---- cuello y cuello de la camisa
    p.hueso('neck_01')
    if larga and not sold:
        p.tubo([nk + Vector((0, 0, -.05)), nk + Vector((0, 0, .06))], [(.112, .118), (.1, .106)], E['interior'], 10, .005)      # camiseta roja
        for sg in (-1, 1):
            p.cajao(nk + lat * sg * .07 + fwd * .075 + Vector((0, 0, .0)), ex3, (.1, .03, .1), top, .8)                       # solapas
    elif sold:
        p.tubo([nk + Vector((0, 0, -.05)), nk + Vector((0, 0, .05))], [(.112, .118), (.1, .106)], E['interior'], 10, .005)
        for sg in (-1, 1):
            p.cajao(nk + lat * sg * .07 + fwd * .075 + Vector((0, 0, .0)), ex3, (.1, .03, .1), top, .8)
    else:
        p.tubo([nk + Vector((0, 0, -.05)), nk + Vector((0, 0, .035))], [(.112, .118), (.1, .106)], E['cuello'], 10, .005)
    p.tubo([nk + Vector((0, 0, -.0)), H('Head') + Vector((0, 0, -.02))], [(.052, .052), (.047, .047)], sk, 8, .008)
    # ---- brazos y manos
    for l, sg in (('l', 1), ('r', -1)):
        ua, la, ha = H('upperarm_' + l), H('lowerarm_' + l), H('hand_' + l)
        p.hueso('clavicle_' + l); p.tubo([nk + lat * sg * .02, ua], [(pec * .46, pec * .46), (pec * .44, pec * .44)], top, 8, .01)
        if larga:
            p.tubo_multi([ua - (la - ua) * .06, ua + (la - ua) * .5, la, la + (ha - la) * .86], [(.1, .1), (.095, .095), (.088, .088), (.08, .08)], top, ['upperarm_' + l] * 2 + ['lowerarm_' + l] * 2, 10)
            p.hueso('lowerarm_' + l)
            p.tubo([la + (ha - la) * .84, ha - (ha - la) * .1], [(.085, .085), (.083, .083)], E['puno'], 10, .004)            # puno
            p.tubo([ha - (ha - la) * .12, ha], [(.046, .046), (.045, .045)], sk, 7, .006)
        else:
            ms = E['mang']
            p.tubo_multi([ua - (la - ua) * .06, ua + (la - ua) * ms], [(.088, .09), (.082, .084)], top, ['upperarm_' + l] * 2, 10)
            p.tubo_multi([ua + (la - ua) * (ms - .06), la, ha - (ha - la) * .08], [(.066, .066), (.058, .058), (.044, .044)], sk, ['upperarm_' + l, 'lowerarm_' + l, 'lowerarm_' + l], 8, .006)
        p.hueso('hand_' + l)
        mano(p, ha, T('hand_' + l) - ha, (T('hand_' + l) - ha).length, fwd, sk[0] if isinstance(sk, list) else sk)
        # insignia en la manga (mili / soldado)
        if mili or sold:
            p.hueso('upperarm_' + l)
            c = ua + (la - ua) * .2 + Vector((0, 0, .1))
            p.tubo([c, c + Z * .01], [(.045, .035), (.045, .035)], E['parche'][0], 8, .0)
            p.tubo([c + Z * .01, c + Z * .016], [(.028, .02), (.028, .02)], E['parche'][1], 8, .0)
            p.cajao(c + Z * .03, ex3, (.05, .06, .012), E['hombrera'])
    # ---- piernas y calzado
    for l, sg in (('l', 1), ('r', -1)):
        th, ca, fo, ba = H('thigh_' + l), H('calf_' + l), H('foot_' + l), H('ball_' + l)
        fin = .17 if larga else .11
        p.tubo_multi([th + Vector((0, 0, .03)), ca, fo + Vector((0, 0, fin + .03))], [(.13, .13), (.105, .105), (.092, .092)], pan, ['thigh_' + l, 'thigh_' + l, 'calf_' + l], 10)
        p.hueso('calf_' + l)
        if E.get('raya'):
            # La raya va pegada a cada pierna y atada al hueso que le toca (antes quedaba flotando y atada a la pantorrilla)
            p.hueso('thigh_' + l)
            p.cajao((th + ca) * .5 + lat * sg * .094, ex3, (.012, .08, .3), E["raya"], 1.0)
            p.hueso('calf_' + l)
            p.cajao((ca + fo) * .5 + lat * sg * .078 + Vector((0, 0, .04)), ex3, (.012, .07, .26), E["raya"], 1.0)
        if E.get('dobladillo'):
            p.tubo([fo + Vector((0, 0, fin + .06)), fo + Vector((0, 0, fin - .02))], [(.098, .103)] * 2, E['dobladillo'], 10, .006)
        sh = .19 if larga else .08
        p.tubo([fo + Vector((0, 0, sh)), fo + Vector((0, 0, .0))], [(.088, .093), (.092, .103)], bot, 10, .01)
        p.hueso('foot_' + l)
        dfw = (ba - fo); dfw.z = 0; dfw = dfw.normalized()
        elip(p, (fo + ba) / 2 + Vector((0, 0, .04)) + dfw * .01, dfw, (ba - fo).length * .75 + .1, .07, .06, bot, sub=1)
        elip(p, (fo + ba) / 2 + Vector((0, 0, -.005)) + dfw * .01, dfw, (ba - fo).length * .75 + .11, .075, .022, E['suela'], sub=1)
        if E.get('bolsillo_pierna'):
            p.hueso('thigh_' + l)
            p.cajao(th + (ca - th) * .5 + lat * sg * .13, ex3, (.04, .1, .17), pan, .95)
    # ---- detalles del torso
    p.hueso('spine_03')
    if est:
        if mo == 'estudiante':
            p.cajao(s3 + fwd * pec * 1.13 + lat * pec * .42 + Vector((0, 0, -.05)), ex3, (.09, .014, .1), top, .85)             # bolsillo de la camisa
            p.cajao(nk + fwd * .09 + Vector((0, 0, -.12)), ex3, (.02, .012, .17), E['cuello'][0])                              # tapeta
        # mochila tricolor
        p.hueso('spine_02')
        cm = s2 + Vector((0, 0, .0)) - fwd * (cin * 1.2 + .13)
        p.cajao(cm + Vector((0, 0, -.01)), ex3, (.38, .24, .52), 'c8283a', .86)                                                  # borde rojo
        p.cajao(cm - fwd * .012 + Vector((0, 0, .0)), ex3, (.34, .24, .48), E['mochila'], .86)
        p.cajao(cm - fwd * .115 + Vector((0, 0, -.14)), ex3, (.28, .07, .2), 'f1d230', .95)                                    # bolsillo amarillo
        p.cajao(cm - fwd * .125 + lat * .03 + Vector((0, 0, .15)), ex3, (.26, .04, .11), 'f1d230', .8)                           # solapa amarilla
        p.cajao(cm + Vector((0, 0, .29)), ex3, (.26, .12, .06), 'c8283a', .8)
        for sg in (-1, 1):
            p.cajao(cm + lat * sg * .2 + Vector((0, 0, -.12)) - fwd * .02, ex3, (.06, .15, .2), E['mochila'], .9)                 # bolsillos laterales
            p.tubo([nk + lat * sg * .075 - fwd * .06 + Vector((0, 0, .02)), nk + lat * sg * .1 + Vector((0, 0, .045)),
                    nk + lat * sg * .09 + fwd * pec * 1.0 + Vector((0, 0, -.04)), s2 + lat * sg * .1 + fwd * cin * 1.18 + Vector((0, 0, .02)), s1 + lat * sg * .11 + fwd * cin * 1.1 + Vector((0, 0, -.06))],
                   [(.027, .009)] * 5, '2b2b30', 4, .0)                                                                         # tirantes
            p.cajao(s2 + lat * sg * .1 + fwd * cin * 1.2 + Vector((0, 0, .03)), ex3, (.035, .012, .035), '1c1c20')               # hebilla
    elif mili or sold:
        for sg in (-1, 1):
            p.cajao(s3 + fwd * pec * 1.12 + lat * sg * pec * .5 + Vector((0, 0, -.06)), ex3, (.13, .03, .13), E['bolsillo'], .92)            # bolsillos del pecho
            p.cajao(s3 + fwd * pec * 1.14 + lat * sg * pec * .5 + Vector((0, 0, .04)), ex3, (.13, .026, .05), top)                         # solapa
            p.cajao(s3 + fwd * pec * 1.15 + lat * sg * pec * .5 + Vector((0, 0, .13)), ex3, (.11, .014, .035), E['cinta'])                  # cinta del nombre
        p.hueso('spine_01')
        for sg in (-1, 1):
            p.cajao(s1 + fwd * cin * 1.17 + lat * sg * cin * .55 + Vector((0, 0, -.08)), ex3, (.15, .04, .15), E['bolsillo'], .92)       # bolsillos de abajo
        p.cajao(s2 + fwd * cin * 1.2 + Vector((0, 0, .05)), ex3, (.022, .014, .022), E['boton'])
        p.cajao(s1 + fwd * cin * 1.2 + Vector((0, 0, .02)), ex3, (.022, .014, .022), E['boton'])
        p.hueso('spine_03')
        for sg in (-1, 1):
            p.cajao(nk + lat * sg * .17 + Vector((0, 0, .04)), ex3, (.13, .07, .018), E['hombrera'])                                 # hombreras
        if mo in ('miliciana', 'miliciano'):
            p.hueso('spine_02')
            a0 = nk - lat * pec * .5 + fwd * pec * .55 + Vector((0, 0, .02))
            a1 = pel + lat * hip * 1.0 + fwd * hip * 1.3 + Vector((0, 0, .1))
            p.tubo([a0, (a0 + a1) / 2 + fwd * .03, a1], [(.022, .035)] * 3, E['correa'], 4, .006)                                  # correa cruzada
            if mo == 'miliciano':
                p.cajao(pel + lat * hip * 1.15 + fwd * .04 + Vector((0, 0, .02)), ex3, (.07, .1, .13), E['correa'], .9)               # cartuchera
        if sold:
            p.hueso('spine_01')
            p.tubo([s1 + Vector((0, 0, -.1)), s1 + Vector((0, 0, -.04))], [(cin * 1.2, cin * 1.3)] * 2, '25252a', 8, .004)             # cinturon
            p.cajao(s1 + fwd * cin * 1.3 + Vector((0, 0, -.07)), ex3, (.1, .03, .075), '3a3a40')                                      # hebilla
            for sg in (-1, 1):
                for k in (1, 2):
                    p.cajao(s1 + fwd * cin * 1.15 + lat * sg * (.07 + .09 * k) + Vector((0, 0, -.07)), ex3, (.07, .06, .1), E['bolsa'], .9)
            c = s3 + fwd * pec * 1.15 + lat * pec * -.5 + Vector((0, 0, .13))
            for k, col in enumerate(('f1d230', '2b4aa8', 'c8283a')):
                p.cajao(c + Vector((0, 0, .012 - .012 * k)), ex3, (.1, .012, .012), col)                                              # bandera
    # ---- cabeza
    hd = H('Head'); hl = .3; cen = hd + Vector((0, 0, .085)); CEN = cen
    p.hueso('Head')
    p.esfera(cen + Vector((0, 0, hl * .04)), hl * .5, sk, (.86, .94, 1.0), .018, 2)
    cara(p, cen, hl, fwd, lat, sk, ojos=True, boca=True, nariz=True)
    pelo = E['pelo']
    gorro = E.get('gorro')
    # pelo
    if gorro != 'boina' and gorro != 'cubo':
        p.esfera(cen + Vector((0, 0, hl * .14)) - fwd * hl * .22, hl * .53, pelo, (1.0, 1.0, .92), .03, 1)
    else:
        p.esfera(cen + Vector((0, 0, hl * .06)) - fwd * hl * .2, hl * .53, pelo, (1.0, 1.0, .92), .03, 1)
    if E.get('pelo_largo'):
        elip(p, cen - fwd * hl * .3 + Vector((0, 0, -hl * .78)), Z, hl * .85, hl * .55, hl * .28, pelo, ref=fwd, sub=1, jit=.02)
        for sg in (-1, 1):
            p.tubo([cen + lat * sg * hl * .5 + Vector((0, 0, hl * .05)) - fwd * hl * .05, cen + lat * sg * hl * .54 + Vector((0, 0, -hl * .5)),
                    cen + lat * sg * hl * .52 + fwd * hl * .08 + Vector((0, 0, -hl * 1.15))], [(hl * .08, hl * .2), (hl * .08, hl * .2), (hl * .06, hl * .14)], pelo, 6, .012)
    elif E.get('pelo_medio'):
        elip(p, cen - fwd * hl * .3 + Vector((0, 0, -hl * .5)), Z, hl * .55, hl * .52, hl * .26, pelo, ref=fwd, sub=1, jit=.02)
    else:
        p.cajao(cen + fwd * hl * .36 + Vector((0, 0, hl * .36)), ex3, (hl * .5, hl * .12, hl * .08), pelo)                          # flequillo corto
    # sombrero
    if gorro == 'cubo':
        p.tubo([cen + Vector((0, 0, hl * .2)), cen + Vector((0, 0, hl * .55))], [(hl * .6, hl * .62), (hl * .5, hl * .52)], E['gorro_c'], 10, .01)
        p.esfera(cen + Vector((0, 0, hl * .55)), hl * .5, E['gorro_c'], (1, 1.02, .35), .02, 1)
        elip(p, cen + Vector((0, 0, hl * .2)), lat, hl * .98, hl * .98, hl * .035, E['gorro_c'], ref=Z, sub=2, jit=.01)
        p.tubo([cen + Vector((0, 0, hl * .27)), cen + Vector((0, 0, hl * .34))], [(hl * .625, hl * .64)] * 2, '4a4a44', 10, .0)    # banda
        c = cen + fwd * hl * .55 + Vector((0, 0, hl * .46))
        p.tubo([c - fwd * .02, c + fwd * .005], [(hl * .14, hl * .14)] * 2, 'c8283a', 8, .0)
        p.tubo([c + fwd * .005, c + fwd * .012], [(hl * .08, hl * .08)] * 2, '2b3a58', 8, .0)
    elif gorro == 'gorra':
        p.esfera(cen + Vector((0, 0, hl * .34)), hl * .56, E['gorro_c'], (1, 1.04, .78), .02, 1)
        p.tubo([cen + Vector((0, 0, hl * .24)), cen + Vector((0, 0, hl * .44))], [(hl * .57, hl * .59), (hl * .56, hl * .58)], E['gorro_c'], 10, .006)
        elip(p, cen + fwd * hl * .58 + Vector((0, 0, hl * .36)), lat, hl * .38, hl * .3, hl * .03, E['gorro_c'], ref=Z, sub=1, jit=.01)    # visera
        c = cen + fwd * hl * .5 + Vector((0, 0, hl * .42))
        p.tubo([c - fwd * .02, c + fwd * .005], [(hl * .14, hl * .14)] * 2, 'c8283a', 8, .0)
        p.tubo([c + fwd * .005, c + fwd * .012], [(hl * .08, hl * .08)] * 2, '3c5a3a', 8, .0)
    elif gorro == 'boina':
        elip(p, cen + lat * hl * .07 + Vector((0, 0, hl * .36)), lat, hl * .66, hl * .6, hl * .2, E['gorro_c'], ref=Z, sub=2, jit=.025)
        p.tubo([cen + Vector((0, 0, hl * .2)), cen + Vector((0, 0, hl * .33))], [(hl * .56, hl * .58), (hl * .6, hl * .62)], E['gorro_c'], 10, .008)
        c = cen + fwd * hl * .42 + lat * hl * .32 + Vector((0, 0, hl * .4))
        p.tubo([c - fwd * .02, c + fwd * .006], [(hl * .13, hl * .13)] * 2, 'e9c630', 8, .0)
        p.tubo([c + fwd * .006, c + fwd * .013], [(hl * .08, hl * .08)] * 2, '2b4aa8', 8, .0)
    p.cerrar()
    return p

construir_base = construir
def construir(E, nombre, arm):
    return construir_civil(E, nombre, arm)

CAM = ['d8cdb5', 'c9bea4', 'e2d9c4', 'bfb49a']
EST = dict(modelo='estudiante', sk=['d9ab8a', 'e3b898', 'cf9f80', 'ecc4a4'], top=['5b8fc4', '4f7fb3', '6a9bd0'], cuello=['6a9bd0', '7aa6d8'], mang=.38,
           pan=['34456a', '2d3b5c', '3d4f78'], bota=['8a5a3a', '7a4c2f'], suela='3a2a22', dobladillo=['6b8fc0', '5f84b6'], mochila=['3f4fa0', '4a5cb0'],
           pelo=['3a2f36', '463a42', '2f262c'], pelo_medio=False)
ESTM = dict(EST, modelo='estudiante_m', sk=['e8bf9f', 'efcaac', 'dcae8e', 'f3d2b6'], top=['f0ebe0', 'e4ddcf', 'f7f3ea'], cuello=['f7f3ea', 'ece6da'], mang=.3,
            pan=['5b82b8', '6d93c8', '4a70a6'], bota=['d03a3a', 'c02c2c'], suela='f3efe8', dobladillo=['7fa0d0', '6f92c4'], pelo=['5a3e34', '6b4a3e', '4b3329'], pelo_largo=True)
MILI = dict(modelo='miliciano', sk=['b98b68', 'c4967a', 'ae8060', 'cc9f80'], top=CAM, pan=CAM, bota=['34343a', '2c2c32', '3c3c42'], suela='1c1c20', raya='c8283a',
            interior='d23a30', puno=['e5dcc6', 'd8cdb5'], parche=('c8283a', 'f0ece4'), hombrera='8a6a4a', bolsillo=['c4b99f', 'b8ad94'], cinta='6b6a58', boton='8a8a70',
            correa='7a6f3a', pelo=['2a1f1a', '33261f'], gorro='gorra', gorro_c=['dcd2bb', 'cfc5ac'], bolsillo_pierna=True)
MILIA = dict(MILI, modelo='miliciana', sk=['c4967a', 'cfa184', 'b98b6e', 'd6ab8f'], pelo=['6b4a3e', '5a3e34', '7a5a4a'], pelo_medio=True, gorro='cubo', gorro_c=['dcd2bb', 'cfc5ac', 'e5dcc6'])
SOLD = dict(modelo='soldado', sk=['d2a47e', 'dcae8e', 'c89a76', 'e2b898'], top=['4d5e38', '6b7c4b', '2f3b25', '8c9c6c', '3e4a2e'], pan=['4d5e38', '6b7c4b', '2f3b25', '8c9c6c', '3e4a2e'],
            bota=['5d6a3e', '4a5632', '6b7c4b'], suela='1c1c20', interior='6b7c4b', puno=['3e4a2e', '4d5e38'], parche=('2b4aa8', 'f1d230'), hombrera='4a5632',
            bolsillo=['5a6a42', '4a5a36'], cinta='8a8a5a', boton='3a4a2a', bolsa='4a5632', pelo=['2f2420', '3a2d27'], gorro='boina', gorro_c=['d6193a', 'c0152f', 'e02a45'], bolsillo_pierna=True)
SOLDUS = dict(modelo='soldado', sk=['d2a47e', 'dcae8e', 'c89a76', 'e2b898', '8a5a3c'], top=['8b7d5a', 'a39470', '6e6446', 'b5a67e', '5a5238'], pan=['8b7d5a', 'a39470', '6e6446', 'b5a67e', '5a5238'],
              bota=['6b5a3e', '5a4a32', '7a6a4a'], suela='1c1c20', interior='8b7d5a', puno=['6e6446', '5a5238'], parche=('b22234', '3c3b6e'), hombrera='6e6446',
              bolsillo=['7b6d4c', '6e6446'], cinta='8a8a5a', boton='4a4430', bolsa='5a5238', pelo=['3a2d27', '5a4030', '8a7050'], gorro='gorra', gorro_c=['8b7d5a', '7a6c4a', '6e6446'], bolsillo_pierna=True)
guardar('estudiante', EST)
guardar('estudiante_mujer', ESTM)
guardar('miliciana', MILIA)
guardar('miliciano', MILI)
guardar('soldado_boina', SOLD)
guardar('soldado_eeuu', SOLDUS)
