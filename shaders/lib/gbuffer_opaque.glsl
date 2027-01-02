// G-buffer de objetos opacos: grava albedo/normal/lightmap/material.
// A iluminação acontece depois, em deferred.fsh.
#include "/lib/common.glsl"

uniform int currentRenderedItemId;

#ifdef VSH
in vec4 mc_Entity;
#ifdef PROGRAM_TERRAIN
in vec2 mc_midTexCoord;
#endif
out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;
out vec3 normal;
out vec3 worldPos;
flat out int matId;
flat out vec2 cherenkov;
flat out int glowKind; // 1 = plasma do Tokamak, 2 = meteoro, 3 = foguete, 4 = escudo magnético, 5 = aniquilação,
                       // 6 = lava de Io, 7 = fungo com brilho fraco, 8 = bola de plasma de fusão,
                       // 9 = bola de antimatéria, 10 = clarão do tiro,
                       // 11 = janela do Separador Elementar, 12 = Assimilador, 13 = Placa de Teleporte,
                       // 14 = Âncora de Esmeralda,
                       // 100 + n = lâmpadas e luzinhas do ID de luz 10227 + n (P27, P29 a P32)
#ifdef PROGRAM_ENTITIES
uniform int entityId;
#endif
#ifdef PROGRAM_BLOCK
uniform int blockEntityId;
#endif
#ifdef PROGRAM_ENTITIES_TRANSLUCENT
flat out int isSlime;
out vec3 vViewPos;
#endif
#ifdef PROGRAM_TERRAIN
// para o geometry shader (gbuffers_terrain.gsh): folhas dos dois lados
out vec3 gViewPos;
flat out int gLeaf;
#endif

void main() {
    gl_Position = taaJitter((gl_ProjectionMatrix * (gl_ModelViewMatrix * gl_Vertex)));
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord  = clamp(lmcoord * 33.05 / 32.0 - 1.05 / 32.0, 0.0, 1.0);
    glcolor  = gl_Color;
    normal   = normalize(gl_NormalMatrix * gl_Normal);
    vec3 viewPos = (gl_ModelViewMatrix * gl_Vertex).xyz;
    worldPos = viewToFeet(viewPos) + cameraPosition;
    #if defined PROGRAM_TERRAIN
    int id = int(mc_Entity.x + 0.5);
    #elif defined PROGRAM_ENTITIES || defined PROGRAM_HAND
    int id = currentRenderedItemId; // item.properties: itens radioativos na mão/no chão
    #else
    int id = 0;
    #endif
    #if defined PROGRAM_TERRAIN && defined WAVING_FOLIAGE
    // folhas e plantas ao vento (a mesma conta no shadow.vsh, para a sombra acompanhar)
    float wamt = windAmount(id, texcoord.y < mc_midTexCoord.y);
    if (wamt > 0.0) {
        vec3 wo = windOffset(worldPos, wamt);
        worldPos += wo;
        viewPos += mat3(gbufferModelView) * wo;
        gl_Position = taaJitter(gl_ProjectionMatrix * vec4(viewPos, 1.0));
    }
    #endif
    #ifdef PROGRAM_TERRAIN
    gViewPos = viewPos;
    gLeaf = id == ID_LEAVES ? 1 : 0;
    #endif
    matId = idToMaterial(id);
    cherenkov = cherenkovLevels(id);
    glowKind = id == ID_FUSION_PLASMA ? 1 : (id == ID_SHIELD_AURORA ? 4 : (id == ID_ANNIHILATION ? 5 : 0));
    if (id == ID_SILICATE_LAVA) glowKind = 6;
    if (id == ID_SEPARATOR_PLASMA) glowKind = 11;
    if (id == ID_ASSEMBLY_FIELD)   glowKind = 12;
    if (id == ID_TELEPORT_FIELD)   glowKind = 13;
    if (id == ID_EMERALD_ANCHOR)   glowKind = 14;
    if (id >= ID_LAMP_FIRST && id <= ID_LAMP_LAST) glowKind = 100 + id - ID_LAMP_FIRST;
    if (id == ID_GLOW_PLANT || id == ID_GLOW_SOLID) glowKind = 7;
    if (id >= ID_STUDY_CRT && id <= ID_STUDY_HOLO) glowKind = 15 + id - ID_STUDY_CRT; // P34
    if (id == ID_GAS_MANTLE)  glowKind = 18; // P37 (o bloco é translúcido; aqui só se vier sólido)
    if (id == ID_POCKET_WALL) glowKind = 19; // P36
    if (id == ID_POCKET_BASE) glowKind = 20; // P36
    if (id == ID_DIGITAL_CLOCK) glowKind = 21; // P40: a caixa (o brilho comum acenderia o ferro)
    if (id == ID_WOOD_STOVE)    glowKind = 22; // P41
    if (id == ID_GAS_STOVE)     glowKind = 23; // P41
    #ifdef PROGRAM_BLOCK
    // P27: as luzinhas da Estufa de Cúpula são desenhadas pelo renderizador da base (entidade de bloco)
    if (blockEntityId >= 10227 && blockEntityId <= 10229) glowKind = 100 + blockEntityId - ID_LAMP_FIRST;
    // P40: os dígitos do Relógio de LED são texto desenhado pelo renderizador do bloco
    if (blockEntityId == ID_DIGITAL_CLOCK) glowKind = 24;
    #endif
    #ifdef PROGRAM_ENTITIES
    if (entityId == ID_METEOR) glowKind = 2;
    if (entityId == ID_ROCKET)  glowKind = 3;
    if (entityId == ID_FUSION_BOLT)    glowKind = 8;
    if (entityId == ID_ANTIMATTER_ORB) glowKind = 9;
    if (entityId == ID_MUZZLE_FLASH)   glowKind = 10;
    #endif
    #ifdef PROGRAM_ENTITIES_TRANSLUCENT
    isSlime = (entityId == ID_SLIME) ? 1 : 0;
    vViewPos = viewPos;
    #endif
}
#endif

#if defined GSH && defined PROGRAM_TERRAIN
// Folhas dos dois lados. O Minecraft desenha cada face de folha só de um lado (o de fora do bloco) e a
// placa de vídeo descarta o lado de trás. Olhando uma árvore, os vãos das folhas da frente mostram o
// céu onde deveriam aparecer as folhas do outro lado (as faces delas apontam para longe da câmera).
// Aqui cada triângulo de folha sai duas vezes: o original e uma cópia com a ordem dos vértices
// invertida e a normal virada, que a placa desenha quando o original está de costas.
// A cópia fica um pouco mais longe da câmera (cresce com a distância, por causa da precisão do
// depth), para não brigar com a face do bloco vizinho que está no mesmo plano.
// Só vale onde o Sodium manda as faces: com "Use Block Face Culling" ligado, ele nem envia as faces
// que apontam para longe da câmera em seções inteiras (16x16x16), e essas continuam faltando.
layout(triangles) in;
layout(triangle_strip, max_vertices = 6) out;

in vec2 texcoord[];
in vec2 lmcoord[];
in vec4 glcolor[];
in vec3 normal[];
in vec3 worldPos[];
flat in int matId[];
flat in vec2 cherenkov[];
flat in int glowKind[];
in vec3 gViewPos[];
flat in int gLeaf[];

out vec2 fTexcoord;
out vec2 fLmcoord;
out vec4 fGlcolor;
out vec3 fNormal;
out vec3 fWorldPos;
flat out int fMatId;
flat out vec2 fCherenkov;
flat out int fGlowKind;

void emitCopy(int i, bool back) {
    fTexcoord = texcoord[i]; fLmcoord = lmcoord[i]; fGlcolor = glcolor[i];
    fWorldPos = worldPos[i]; fMatId = matId[i]; fCherenkov = cherenkov[i]; fGlowKind = glowKind[i];
    if (back) {
        fNormal = -normal[i];
        float d = length(gViewPos[i]);
        vec3 vp = gViewPos[i] * (1.0 + 3e-4 + d * 2e-6);
        gl_Position = taaJitter(gbufferProjection * vec4(vp, 1.0));
    } else {
        fNormal = normal[i];
        gl_Position = gl_in[i].gl_Position;
    }
    EmitVertex();
}

void main() {
    for (int i = 0; i < 3; i++) emitCopy(i, false);
    EndPrimitive();
    #ifdef DOUBLE_SIDED_LEAVES
    if (gLeaf[0] == 1) {
        emitCopy(0, true); emitCopy(2, true); emitCopy(1, true); // ordem invertida = lado de trás
        EndPrimitive();
    }
    #endif
}
#endif

#ifdef FSH
uniform sampler2D gtexture;
uniform vec4 entityColor;

#ifdef PROGRAM_TERRAIN
// no terreno as entradas vêm do geometry shader, que não pode repetir os nomes de entrada na saída
#define texcoord fTexcoord
#define lmcoord fLmcoord
#define glcolor fGlcolor
#define normal fNormal
#define worldPos fWorldPos
#define matId fMatId
#define cherenkov fCherenkov
#define glowKind fGlowKind
#endif
in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 normal;
in vec3 worldPos;
flat in int matId;
flat in vec2 cherenkov;
flat in int glowKind;
#ifdef PROGRAM_ENTITIES_TRANSLUCENT
flat in int isSlime;
in vec3 vViewPos;
#endif

/* RENDERTARGETS: 0,1,2,3,6 */
layout(location = 0) out vec4 outAlbedo;
layout(location = 1) out vec4 outNormal;
layout(location = 2) out vec4 outLight;
layout(location = 3) out vec4 outEmissive;
layout(location = 4) out vec4 outWetGlow;

void main() {
    vec4 albedo = texture(gtexture, texcoord) * glcolor;
    #ifdef PROGRAM_ENTITIES
    albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a); // flash vermelho de dano
    #endif
    if (albedo.a < 0.1) discard;
    float coverage = 1.0; // > 0 e < 1 só na membrana do slime (mistura no G-buffer)
    #if defined PROGRAM_ENTITIES_TRANSLUCENT && defined SLIME_TRANSLUCENT
    if (isSlime == 1) {
        // camada de fora do slime = membrana de uma célula: fina de frente, densa na borda
        // (como uma bolha vista de lado), deixando ver o miolo, os olhos e a boca por dentro.
        // A cor mistura com o que já está no G-buffer (o miolo); normal e lightmap ficam os
        // da membrana (blend desligado nesses buffers em shaders.properties).
        float ndv = abs(dot(normalize(normal), normalize(-vViewPos)));
        coverage = mix(SLIME_OPACITY, 0.92, pow(1.0 - ndv, 2.5));
        albedo.rgb = mix(albedo.rgb, albedo.rgb * 1.15 + vec3(0.03, 0.06, 0.02), 0.5); // membrana mais clara
    }
    #endif

    float lum = dot(albedo.rgb, vec3(0.299, 0.587, 0.114));
    vec3 emissive = vec3(0.0);
    int mat = matId;

    if (mat == MAT_EMISSIVE) {
        // só as partes claras da textura brilham (chama da tocha, miolo da lâmpada...)
        emissive = toLinear(albedo.rgb) * emissiveMask(albedo.rgb) * EMISSIVE_STRENGTH;
    }
    if (glowKind == 1) {
        // anel do Tokamak aceso: as partes rosadas/violeta da textura brilham como plasma quente
        float mx = max(albedo.r, max(albedo.g, albedo.b));
        float pink = smoothstep(0.08, 0.30, min(albedo.r, albedo.b) - albedo.g) * smoothstep(0.35, 0.8, mx);
        float pulse = 0.94 + 0.06 * sin(frameTimeCounter * 1.7 + dot(floor(worldPos + 0.001), vec3(1.3, 2.1, 1.7)));
        emissive = max(emissive, toLinear(lightSourceColor(ID_FUSION_PLASMA).rgb) * pink * pulse * EMISSIVE_STRENGTH * PLASMA_GLOW);
    }
    if (glowKind == 4) {
        // escudo magnético: o centro verde brilha como aurora, com um pulso lento (~3 s)
        float mx = max(albedo.r, max(albedo.g, albedo.b));
        float green = smoothstep(0.05, 0.25, albedo.g - max(albedo.r, albedo.b) * 0.85) * smoothstep(0.3, 0.7, mx);
        float pulse = 0.75 + 0.25 * sin(frameTimeCounter * 2.1);
        emissive = max(emissive, toLinear(lightSourceColor(ID_SHIELD_AURORA).rgb) * green * pulse * EMISSIVE_STRENGTH * EXOTIC_GLOW);
    }
    if (glowKind == 5) {
        // reator de aniquilação aceso: as partes claras brilham branco-azulado, duro e constante
        float mx = max(albedo.r, max(albedo.g, albedo.b));
        emissive = max(emissive, toLinear(lightSourceColor(ID_ANNIHILATION).rgb) * smoothstep(0.6, 0.9, mx) * EMISSIVE_STRENGTH * 1.5 * EXOTIC_GLOW);
    }
    if (glowKind == 2) {
        // meteoro: a rocha inteira em brasa branca, mais forte nas partes claras
        emissive = toLinear(lightSourceColor(ID_WHITE_HOT).rgb) * (0.6 + 0.8 * lum) * EMISSIVE_STRENGTH * METEOR_GLOW;
    }
    if (glowKind == 3) {
        // foguete: só as partes de cor de chama (laranja e amarelo saturados) brilham; a pintura não
        float mx = max(albedo.r, max(albedo.g, albedo.b));
        float mn = min(albedo.r, min(albedo.g, albedo.b));
        float sat = (mx - mn) / max(mx, 1e-4);
        // só laranja/amarelo bem claros (chama); a turbobomba pintada do motor de querosene (200,140,60) fica de fora
        float flame = smoothstep(0.88, 0.97, albedo.r) * smoothstep(0.5, 0.65, albedo.g) * smoothstep(0.45, 0.7, sat) * step(albedo.b, albedo.g);
        emissive = max(emissive, toLinear(mix(albedo.rgb, lightSourceColor(ID_FURNACE_GLOW).rgb, 0.4)) * flame * EMISSIVE_STRENGTH * ROCKET_GLOW);
    }
    if (glowKind == 6) {
        // lava de Io: silicato a ~1600 °C, mais quente que a lava da Terra; brilha inteira, amarela e clara
        emissive = toLinear(albedo.rgb) * (0.55 + 0.45 * emissiveMask(albedo.rgb)) * EMISSIVE_STRENGTH * IO_LAVA_GLOW;
    }
    if (glowKind == 11) {
        // Separador Elementar aceso (P23): só a janela da tocha de argônio brilha. Na textura acesa, todo
        // pixel da janela tem azul = 255 e a moldura no máximo 184 (cobre e parafusos ficam normais).
        // Tremor leve e rápido de tocha de plasma, bem menor que o do fogo.
        float win = smoothstep(0.86, 0.94, texture(gtexture, texcoord).b);
        float t = frameTimeCounter;
        float flick = 1.0 + 0.04 * sin(t * 37.0) * sin(t * 13.7 + 0.8) + 0.02 * sin(t * 71.0);
        emissive = toLinear(mix(albedo.rgb, lightSourceColor(ID_SEPARATOR_PLASMA).rgb, 0.3)) * win * flick * EMISSIVE_STRENGTH * SEPARATOR_GLOW;
    }
    if (glowKind >= 12 && glowKind <= 14) {
        // P24 a P26: só as partes acesas da textura brilham. As regras vêm das cores medidas nas texturas
        // do mod (sRGB da textura, sem a cor do vértice) e não pegam a moldura nem as outras faces.
        vec3 t = texture(gtexture, texcoord).rgb;
        float tm = frameTimeCounter;
        float mask, pulse; int lid;
        if (glowKind == 12) {
            // Assimilador: janela ciano/branca (verde >= 0,95 ou verde bem acima do vermelho); a placa
            // violeta do topo e da base tem azul alto, por isso o corte não usa o azul. Tremeluz lento.
            mask = max(smoothstep(0.92, 0.96, t.g), smoothstep(0.17, 0.21, t.g - t.r));
            pulse = 0.90 + 0.06 * sin(tm * 1.7) + 0.04 * sin(tm * 4.3 + 1.1);
            lid = ID_ASSEMBLY_FIELD;
        } else if (glowKind == 13) {
            // Placa de Teleporte: anéis lilás e centro branco do topo (azul ~1 e verde >= 0,72); a faixa
            // lilás das laterais (verde 0,59) fica de fora. Respira devagar (~4 s).
            mask = smoothstep(0.96, 0.98, t.b) * smoothstep(0.69, 0.73, t.g);
            pulse = 0.78 + 0.22 * sin(tm * 1.57);
            lid = ID_TELEPORT_FIELD;
        } else {
            // Âncoras: runas e veios verdes claros (verde bem acima do vermelho e claro); o ouro, o roxo
            // e as runas escuras da base apagada ficam de fora. Pulsa no ritmo da gema (~3,9 s).
            mask = smoothstep(0.12, 0.16, t.g - t.r) * smoothstep(0.66, 0.72, t.g);
            pulse = 0.82 + 0.18 * sin(tm * 6.2832 / 3.9);
            lid = ID_EMERALD_ANCHOR;
        }
        emissive = toLinear(mix(albedo.rgb, lightSourceColor(lid).rgb, 0.3)) * mask * pulse * EMISSIVE_STRENGTH * FICTION_GLOW;
    }
    if (glowKind >= 100) {
        // P27, P29 a P32: só a parte acesa de cada textura brilha. As regras vêm das cores das texturas
        // do mod (sRGB, sem a cor do vértice); o soquete, o fio, a calha e a moldura ficam normais.
        vec3 t = texture(gtexture, texcoord).rgb;
        float tl = dot(t, vec3(0.299, 0.587, 0.114));
        int lid = ID_LAMP_FIRST + glowKind - 100;
        float mask = 0.0, k = LAMP_GLOW;
        if (lid <= 10229) {
            // luzinha da estufa: textura branca tingida pelo renderizador (cor forte no vértice), em luz máxima.
            // A cúpula e a planta dentro dela não têm vértice colorido tão saturado.
            float gs = (max(glcolor.r, max(glcolor.g, glcolor.b)) - min(glcolor.r, min(glcolor.g, glcolor.b)))
                     / max(max(glcolor.r, max(glcolor.g, glcolor.b)), 1e-3);
            mask = smoothstep(0.45, 0.65, gs) * smoothstep(0.82, 0.9, tl) * smoothstep(0.9, 0.97, min(lmcoord.x, lmcoord.y));
        } else if (lid == 10230 || lid == 10231) {
            // bulbo de carvão / tungstênio: o vidro aceso (laranja ou creme) brilha; o filamento é o ponto quente
            float glass = smoothstep(0.70, 0.76, t.r) * smoothstep(lid == 10230 ? 0.15 : 0.12, lid == 10230 ? 0.22 : 0.18, t.r - t.b);
            float hot = smoothstep(0.92, 0.97, tl);
            mask = max(glass, hot) * (1.0 + 1.5 * hot);
        } else if (lid == 10232) {
            // tubo fluorescente: o tubo inteiro, por igual (a calha é um pouco mais escura)
            mask = smoothstep(0.905, 0.925, tl);
        } else if (lid == 10233) {
            mask = smoothstep(0.95, 0.97, tl); // face do painel LED
        } else if (lid == 10234 || lid == 10235) {
            // um pixel só, a luzinha do Quadro de Luz
            vec3 c = lid == 10234 ? vec3(80.0, 230.0, 90.0) / 255.0 : vec3(255.0, 200.0, 40.0) / 255.0;
            vec3 d = abs(t - c);
            mask = 1.0 - smoothstep(0.02, 0.05, max(d.r, max(d.g, d.b)));
        } else if (lid <= 10251) {
            // pontos quânticos: a cor exata da face acesa e os pontos brancos; a moldura e a calha não
            vec3 d = abs(t - quantumDotSrgb(lid - 10236));
            mask = max(1.0 - smoothstep(0.004, 0.012, max(d.r, max(d.g, d.b))), smoothstep(0.97, 0.99, min(t.r, min(t.g, t.b))));
        } else if (lid == 10252) {
            // Estação de Nanorreparo: disco azul-claro e os pontinhos brancos dele (ecf4ff; a borda da moldura
            // é edf5ff, um tom acima). Cada pontinho cintila sozinho, como um enxame se mexendo.
            vec3 d = abs(t - vec3(236.0, 244.0, 255.0) / 255.0);
            float dots = 1.0 - smoothstep(0.0015, 0.003, max(d.r, max(d.g, d.b)));
            mask = max(smoothstep(0.18, 0.26, t.b - t.r) * step(0.3, t.b), dots);
            vec3 cell = floor(worldPos * 16.0 + 0.001);
            float h = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719)) + floor(frameTimeCounter * 9.0) * 0.37) * 43758.5453);
            mask *= 0.70 + 0.45 * h + 0.08 * sin(frameTimeCounter * 3.1);
            k = FICTION_GLOW;
        } else {
            // Computador de Voo: só os traços azuis e verdes da tela
            mask = smoothstep(0.25, 0.35, max(t.g, t.b) - t.r) * smoothstep(0.55, 0.7, max(t.g, t.b));
        }
        emissive = toLinear(albedo.rgb) * mask * EMISSIVE_STRENGTH * k;
    }
    if (glowKind == 19) {
        // Parede Dimensional acesa (P36): painel de luz fraco e por igual, sem pulsar. Troca o brilho
        // comum (que acenderia forte a textura clara): são centenas de blocos e o bloom não pode lavar a esfera.
        emissive = toLinear(albedo.rgb) * 0.12 * EMISSIVE_STRENGTH * FICTION_GLOW;
    }
    if (glowKind == 21) emissive = vec3(0.0); // caixa preta e aro de ferro do Relógio de LED
    if (glowKind == 24) {
        // dígitos do Relógio de LED (P40): texto verde (96, 255, 128) na cor do vértice, com luz cheia;
        // o resto do que o renderizador desenha (nada, no relógio de LED) fica sem brilho
        vec3 g = glcolor.rgb;
        float green = smoothstep(0.35, 0.5, g.g - max(g.r, g.b)) * step(0.9, g.g);
        emissive = toLinear(albedo.rgb) * green * step(0.1, albedo.a) * EMISSIVE_STRENGTH * LAMP_GLOW * 1.2;
    }
    if (glowKind == 22 || glowKind == 23) {
        // fogões acesos (P41): só o fogo da boca e das bocas de cima. Lenha: laranja (236..250, 120..140, 30);
        // o barro (~180, 100, 72) e o ferro ficam de fora. Gás: azul (60..90, 140..150, 240..255); o aço não.
        vec3 t = texture(gtexture, texcoord).rgb;
        float mask; float fl;
        float tm = frameTimeCounter;
        if (glowKind == 22) {
            mask = step(0.88, t.r) * step(0.42, t.g) * step(t.g, 0.62) * step(t.b, 0.2);
            fl = 0.88 + 0.08 * sin(tm * 5.3 + worldPos.x * 2.1) * sin(tm * 2.9 + worldPos.z) + 0.04 * sin(tm * 13.0);
        } else {
            mask = step(0.9, t.b) * step(0.5, t.b - t.r);
            fl = 0.95 + 0.05 * sin(tm * 17.0 + dot(worldPos, vec3(3.1, 1.7, 2.3)));
        }
        emissive = toLinear(albedo.rgb) * mask * fl * EMISSIVE_STRENGTH * (glowKind == 22 ? 1.0 : 0.8);
    }
    if (glowKind == 20) {
        // Base de Bolso pronta (P36): só o violeta (200,150,255) do topo; a faixa lateral (190,140,250) não
        vec3 t = texture(gtexture, texcoord).rgb;
        vec3 d = abs(t - vec3(200.0, 150.0, 255.0) / 255.0);
        float mask = 1.0 - smoothstep(0.004, 0.012, max(d.r, max(d.g, d.b)));
        float pulse = 0.78 + 0.22 * sin(frameTimeCounter * 1.57);
        emissive = toLinear(mix(albedo.rgb, lightSourceColor(ID_POCKET_BASE).rgb, 0.3)) * mask * pulse * EMISSIVE_STRENGTH * FICTION_GLOW;
    }
    if ((glowKind >= 15 && glowKind <= 17) || glowKind == 18) {
        // Mesas de Estudo acesas (P34) e Lampião a Gás (P37): só a tela ou o vidro brilha
        int sid = glowKind == 18 ? ID_GAS_MANTLE : ID_STUDY_CRT + glowKind - 15;
        vec3 t = texture(gtexture, texcoord).rgb;
        float mask = studyScreenMask(sid, t) * studyScreenPulse(sid, worldPos, frameTimeCounter);
        emissive = toLinear(mix(albedo.rgb, lightSourceColor(sid).rgb, 0.25)) * mask * EMISSIVE_STRENGTH * studyScreenGlow(sid);
    }
    if (glowKind == 8 || glowKind == 9) {
        // bolas do P22: a textura já tem o miolo branco e a borda colorida; tudo brilha, puxado para a
        // cor pedida pelo mod. São a luz mais forte da cena enquanto voam (o bloom faz o halo).
        vec3 c = glowKind == 8 ? FUSION_BOLT_COLOR : ANTIMATTER_ORB_COLOR;
        float flick = 0.92 + 0.08 * sin(frameTimeCounter * 31.0 + worldPos.x * 3.0);
        emissive = toLinear(mix(albedo.rgb, c, 0.35)) * (1.0 + 2.0 * lum) * EMISSIVE_STRENGTH * BOLT_GLOW * flick;
        coverage = albedo.a; // borda macia da textura translúcida
    }
    if (glowKind == 10) {
        // clarão do tiro (P21): como o meteoro, mas mais forte e só por 2 ticks; miolo branco-amarelado,
        // pontas laranja (a cor vem da própria textura)
        emissive = toLinear(mix(albedo.rgb, MUZZLE_FLASH_COLOR, 0.25)) * (1.5 + 3.0 * lum) * EMISSIVE_STRENGTH * MUZZLE_GLOW;
        coverage = albedo.a;
    }
    vec2 lmOut = lmcoord;
    #ifdef PROGRAM_ENTITIES_TRANSLUCENT
    // gigante da Super Lua (P42): o mod desenha o corpo translúcido com luz cheia (0xF000F0) a centenas de
    // blocos. Com a luz de bloco 15 ele viraria um vulto alaranjado de tocha; longe assim, nenhuma luz de
    // bloco chega: fica só a luz da noite e ele continua silhueta escura.
    if (lmcoord.x > 0.97 && lmcoord.y > 0.97 && length(vViewPos) > 96.0) lmOut.x = 0.0;
    #endif
    if (glowKind == 7 && lmcoord.x > 0.95 && lmcoord.y > 0.95) {
        // Fungos com fogo-fátuo (armilária, panelo, flor-de-coco; P13 a P15 do mod): os pontinhos vêm
        // numa camada à parte, que o mod desenha emissiva (luz de bloco e de céu no máximo). O bloco tem
        // luminância 0. Aqui os pontinhos ganham só um fulgor verde fraco, que aparece no escuro e
        // some na luz do dia; não entram no mapa de luz colorida nem iluminam os vizinhos.
        // A luz que eles recebem é a do lugar onde a câmera está (o lightmap da camada é falso).
        emissive = toLinear(albedo.rgb) * FUNGUS_GLOW;
        lmOut = clamp(vec2(eyeBrightnessSmooth) / 240.0, 0.0, 1.0) * 0.9;
    }
    vec3 wetGlow = vec3(0.0);
    if (mat == MAT_RADIOACTIVE) {
        // Cherenkov proporcional à radiação: x = intensidade no ar, y = na água (fórmula do mod)
        float phase = dot(floor(worldPos + 0.001), vec3(1.7, 3.1, 2.3));
        float pulse = 0.92 + 0.08 * sin(frameTimeCounter * CHERENKOV_SPEED * 0.5 + phase);
        vec3 glow = CHERENKOV_COLOR * CHERENKOV_STRENGTH * pulse * (0.35 + 0.65 * lum);
        emissive += glow * cherenkov.x;
        wetGlow = glow * max(cherenkov.y - cherenkov.x, 0.0); // o que a água acrescenta
        albedo.rgb = mix(albedo.rgb, albedo.rgb * vec3(0.7, 0.88, 1.15), 0.25 * max(cherenkov.x, cherenkov.y));
        mat = MAT_DEFAULT;
    }

    outAlbedo   = vec4(albedo.rgb, coverage);
    outNormal   = vec4(normalize(normal) * 0.5 + 0.5, 1.0);
    outLight    = vec4(lmOut, float(mat) / 255.0, 1.0);
    outEmissive = vec4(emissive, coverage);
    outWetGlow  = vec4(wetGlow, coverage);
}
#endif
