#if defined IRIS_FEATURE_CUSTOM_IMAGES && defined IRIS_FEATURE_COMPUTE_SHADERS
#extension GL_ARB_shader_image_load_store : require
#endif
#include "/lib/shadows.glsl"
in vec4 mc_Entity;
in vec2 mc_midTexCoord;
#ifndef DIM_ORBIT
uniform mat4 shadowModelViewInverse; // na órbita vem do common.glsl (matriz do Sol de verdade)
#endif
out vec2 texcoord;
out vec4 glcolor;
flat out int isWater;
uniform int entityId;
flat out int isSlime;
flat out int isBolt; // bolas do P22: brilham, não fazem sombra

#ifdef COLORED_LIGHTS_ON
// Mapa 3D de blocos em volta da câmera, refeito a cada quadro (limpo pelo Iris antes da sombra).
// O espalhamento da cor fica no shadowcomp.csh.
in vec4 at_midBlock;          // centro do bloco (xyz * 64) e nível de luz que ele emite (w)
uniform int renderStage;
layout(r32ui) uniform uimage3D voxelImg;
#endif
#ifdef DYN_LIGHTS_ON
// lista das bolas de plasma/antimatéria em voo e dos clarões de tiro (lida na iluminação): uma vaga por bola,
// marcada pelo bloco onde ela está (os vértices da mesma bola caem na mesma vaga)
layout(r32ui) uniform uimage2D dynKeyImg;
layout(rgba32f) uniform image2D dynLightImg;
#endif

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor = gl_Color;
    int id = int(mc_Entity.x + 0.5);
    vec4 sView = gl_ModelViewMatrix * gl_Vertex;
    #ifdef DIM_ORBIT
    sView = orbitFromIrisShadow(sView); // órbita: o mapa de sombras é visto da direção S do mod (P32)
    #endif
    vec4 sView0 = sView; // antes do vento (voxels da luz colorida e bolas de plasma)
    #ifdef WAVING_FOLIAGE
    float wamt = windAmount(id, texcoord.y < mc_midTexCoord.y);
    if (wamt > 0.0) {
        vec3 wfeet = mat3(shadowModelViewInverse) * sView.xyz + shadowModelViewInverse[3].xyz;
        sView.xyz += mat3(shadowModelView) * windOffset(wfeet + cameraPosition, wamt);
    }
    #endif
    gl_Position = gl_ProjectionMatrix * sView;
    gl_Position.xyz = distortShadow(gl_Position.xyz);
    isWater = isWaterId(id) ? 1 : 0;
    isSlime = (entityId == ID_SLIME) ? 1 : 0;
    isBolt = (entityId == ID_FUSION_BOLT || entityId == ID_ANTIMATTER_ORB || entityId == ID_MUZZLE_FLASH) ? 1 : 0;

    #ifdef DYN_LIGHTS_ON
    if (isBolt == 1 && gl_VertexID % 4 == 0) {
        vec3 bView = sView0.xyz;
        vec3 bFeet = mat3(shadowModelViewInverse) * bView + shadowModelViewInverse[3].xyz;
        ivec3 cell = clamp(ivec3(floor(bFeet + fract(cameraPosition))) + 512, ivec3(0), ivec3(1023));
        uint type = entityId == ID_FUSION_BOLT ? 1u : (entityId == ID_ANTIMATTER_ORB ? 2u : 3u);
        uint key = (uint(cell.x) | (uint(cell.y) << 10) | (uint(cell.z) << 20)) + (type << 30);
        for (int i = 0; i < DYN_SLOTS; i++) {
            uint prev = imageAtomicCompSwap(dynKeyImg, ivec2(i, 0), 0u, key);
            if (prev == 0u) { imageStore(dynLightImg, ivec2(i, 0), vec4(bFeet, float(type))); break; }
            if (prev == key) break;
        }
    }
    #endif

    #ifdef COLORED_LIGHTS_ON
    bool terrain = renderStage == MC_RENDER_STAGE_TERRAIN_SOLID || renderStage == MC_RENDER_STAGE_TERRAIN_CUTOUT
                || renderStage == MC_RENDER_STAGE_TERRAIN_CUTOUT_MIPPED || renderStage == MC_RENDER_STAGE_TERRAIN_TRANSLUCENT;
    if (terrain && gl_VertexID % 4 == 0) {
        vec3 shadowView = sView0.xyz;
        vec3 feet = mat3(shadowModelViewInverse) * shadowView + shadowModelViewInverse[3].xyz;
        vec3 center = feet + at_midBlock.xyz / 64.0 + fract(cameraPosition);
        ivec3 v = ivec3(floor(center)) + VOX_SIZE / 2;
        if (all(greaterThanEqual(v, ivec3(0))) && all(lessThan(v, VOX_SIZE))) {
            uint code = 0u;
            bool emits = at_midBlock.w > 0.5 || (id >= ID_LIGHT_FIRST && id <= ID_LIGHT_LAST);
            if (emits) code = voxelCodeFromId(id);
            else if (renderStage == MC_RENDER_STAGE_TERRAIN_SOLID && !isFoliageId(id)) code = 1u;
            if (code > 0u) imageAtomicMax(voxelImg, v, code);
        }
    }
    #endif
}
