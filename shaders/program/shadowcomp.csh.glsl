// Espalha a cor das lâmpadas pelo mapa 3D (um passo por quadro, alternando dois volumes).
// Só a COR vem daqui; a intensidade continua sendo a do lightmap do Minecraft.
#include "/lib/common.glsl"

layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
// o Iris lê workGroups como texto: precisa ser número literal, sem conta
#if COLORED_LIGHT_RANGE == 64
const ivec3 workGroups = ivec3(8, 4, 8);
#else
const ivec3 workGroups = ivec3(16, 8, 16);
#endif

uniform vec3 previousCameraPosition;
layout(r32ui) uniform readonly uimage3D voxelImg;
layout(rgba16f) uniform image3D floodImgA;
layout(rgba16f) uniform image3D floodImgB;
#ifdef FLASH_ON
layout(rgba32f) uniform readonly image2D dynLightImg;
layout(rgba32f) uniform image2D orbPrevImg;
layout(rgba32f) uniform image2D flashImg;

// Clarão da aniquilação (P22): a bola de antimatéria que existia no quadro anterior e sumiu sem
// outra bola por perto aniquilou ali. Guarda o lugar e a hora; a iluminação apaga o clarão em FLASH_TIME.
// (as posições ficam em coordenadas do mundo, porque a câmera anda entre um quadro e outro)
void trackAnnihilation() {
    vec3 cur[DYN_SLOTS];
    float born[DYN_SLOTS]; // quando a bola foi vista pela primeira vez (frameTimeCounter + 1)
    int n = 0;
    for (int i = 0; i < DYN_SLOTS; i++) {
        vec4 d = imageLoad(dynLightImg, ivec2(i, 0));
        if (d.w < 0.5) break;
        if (d.w > 1.5 && d.w < 2.5) { cur[n] = d.xyz + cameraPosition; born[n] = frameTimeCounter + 1.0; n++; }
    }
    for (int i = 0; i < DYN_SLOTS; i++) {
        vec4 p = imageLoad(orbPrevImg, ivec2(i, 0));
        if (p.w < 0.5) break;
        bool still = false;
        // 1 bloco por tick: mesmo a 10 quadros por segundo a bola anda menos de 3,5 blocos entre quadros
        for (int j = 0; j < n; j++) if (distance(cur[j], p.xyz) < 3.5) { still = true; born[j] = min(born[j], p.w); }
        // longe da câmera a bola só saiu do alcance (ou o mundo foi recarregado): não é aniquilação.
        // Aos 200 ticks (10 s) a bola some calada, sem aniquilar: sem clarão.
        float age = frameTimeCounter - (p.w - 1.0);
        bool timedOut = age > ORB_LIFETIME - 0.3 || age < 0.0;
        if (!still && !timedOut && distance(p.xyz, cameraPosition) < 64.0) {
            // vaga livre ou o clarão mais velho
            int best = 0; float oldest = 1e9;
            for (int k = 0; k < FLASH_SLOTS; k++) {
                vec4 f = imageLoad(flashImg, ivec2(k, 0));
                float fage = frameTimeCounter - (f.w - 1.0);
                float score = (f.w < 0.5 || fage < 0.0 || fage > FLASH_TIME) ? -1.0 : f.w;
                if (score < oldest) { oldest = score; best = k; }
            }
            imageStore(flashImg, ivec2(best, 0), vec4(p.xyz, frameTimeCounter + 1.0));
        }
    }
    for (int i = 0; i < DYN_SLOTS; i++)
        imageStore(orbPrevImg, ivec2(i, 0), i < n ? vec4(cur[i], born[i]) : vec4(0.0));
}
#endif

vec4 prevAt(ivec3 p) {
    if (any(lessThan(p, ivec3(0))) || any(greaterThanEqual(p, VOX_SIZE))) return vec4(0.0);
    return (frameCounter % 2 == 0) ? imageLoad(floodImgA, p) : imageLoad(floodImgB, p);
}

void main() {
    ivec3 p = ivec3(gl_GlobalInvocationID);
    #ifdef FLASH_ON
    if (p == ivec3(0)) trackAnnihilation();
    #endif
    // a grade acompanha a câmera em blocos inteiros: lê o quadro anterior no mesmo lugar do mundo
    ivec3 shift = ivec3(floor(cameraPosition)) - ivec3(floor(previousCameraPosition));
    uint code = imageLoad(voxelImg, p).r;

    vec4 outv = vec4(0.0);
    if (code >= 2u) {
        outv = lightSourceColor(idFromVoxelCode(code));
        outv.a *= max(outv.r, max(outv.g, outv.b));
    } else if (code == 0u) {
        ivec3 q = p + shift;
        vec4 s = prevAt(q + ivec3(1, 0, 0)) + prevAt(q - ivec3(1, 0, 0))
               + prevAt(q + ivec3(0, 1, 0)) + prevAt(q - ivec3(0, 1, 0))
               + prevAt(q + ivec3(0, 0, 1)) + prevAt(q - ivec3(0, 0, 1));
        outv = s / 6.0 * 0.995;
    }
    if (frameCounter % 2 == 0) imageStore(floodImgB, p, outv);
    else                       imageStore(floodImgA, p, outv);
}
