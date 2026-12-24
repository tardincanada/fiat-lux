#ifndef SETTINGS_GLSL
#define SETTINGS_GLSL

// ---------- Sombras ----------
const int   shadowMapResolution = 2048; // [1024 2048 3072 4096]
const float shadowDistance      = 128.0; // [64.0 96.0 128.0 160.0 192.0 256.0]
const float shadowDistanceRenderMul = 1.0;
#if defined DIM_ORBIT
// órbita (P33): com o fixed_time 813 do mod, este caminho põe o Sol do Iris exatamente na direção S do Sol da
// órbita. O Iris escolhe a geometria da passada de sombra (faces e seções) pelo Sol dele; se ele apontar para outro
// lado, o casco da estação some do mapa de sombras e o Sol entra pelas paredes.
const float sunPathRotation     = 51.92;
#elif defined DIM_MOON || defined DIM_MARS
// na Lua, em Mercúrio e em Marte o céu é desenhado pelo mod sem inclinar o caminho do sol: a sombra precisa seguir o sol que se vê
const float sunPathRotation     = 0.0;
#else
const float sunPathRotation     = -25.0; // [-40.0 -30.0 -25.0 -15.0 0.0 15.0 25.0 30.0 40.0]
#endif
#define SHADOW_DISTORT 0.85
#define SHADOW_SOFTNESS 1.0 // [0.0 0.5 1.0 1.5 2.0 3.0]

// ---------- Iluminação ----------
#define SUN_BRIGHTNESS 3.0       // [1.5 2.0 2.5 3.0 3.5 4.0 5.0]
#define AMBIENT_STRENGTH 1.0     // [0.5 0.75 1.0 1.25 1.5 2.0]
#define AMBIENT_SKY_SCALE 2.2    // [1.0 1.5 2.0 2.2 2.6 3.0 3.5]
#define GROUND_BOUNCE 0.06       // [0.0 0.03 0.06 0.1 0.15]
#define BLOCKLIGHT_STRENGTH 1.0  // [0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define TORCH_R 1.00 // [0.60 0.70 0.80 0.90 1.00]
#define TORCH_G 0.65 // [0.30 0.40 0.50 0.55 0.60 0.65 0.70 0.80 0.90 1.00]
#define TORCH_B 0.40 // [0.10 0.15 0.20 0.25 0.30 0.40 0.50 0.70 1.00]
#define TORCH_FLICKER
#define HAND_LIGHT
#define COLORED_LIGHTS       // luz colorida no ambiente (cada lâmpada com sua cor); desligue em PCs fracos
// a luz colorida só liga se o Iris e a placa oferecerem imagens e compute shaders
#if defined COLORED_LIGHTS && defined IRIS_FEATURE_CUSTOM_IMAGES && defined IRIS_FEATURE_COMPUTE_SHADERS
#define COLORED_LIGHTS_ON
#endif
#define COLORED_LIGHT_RANGE 128 // [64 128] alcance do mapa de luz colorida, em blocos
#define ARC_FLICKER          // a luz do arco elétrico tremeluz
#define LPS_DESATURATION 1.0 // [0.0 0.25 0.5 0.75 1.0] quanto o sódio de baixa pressão apaga as cores
#define MIN_LIGHT 0.015          // [0.0 0.005 0.01 0.015 0.02 0.03 0.05]
#define EMISSIVE_STRENGTH 2.0    // [0.5 1.0 1.5 2.0 3.0 4.0]

// ---------- Água ----------
#define WATER_REFLECTIONS
#define WATER_REFRACTION
#define REFRACTION_STRENGTH 1.0  // [0.5 0.75 1.0 1.5 2.0]
#define ICE_TEXTURE 0.35 // [0.0 0.2 0.35 0.5 0.75]  relevo sutil na superfície do gelo (geada e riscos)
#define SNELL_WINDOW
#define WAVING_FOLIAGE
#define DOUBLE_SIDED_LEAVES // folhas dos dois lados (geometry shader; ver gbuffer_opaque.glsl)
#define WIND_STRENGTH 1.0   // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define WIND_SPEED 1.0      // [0.5 0.75 1.0 1.25 1.5]
#define WATER_WAVE_TYPE 1    // [0 1 2]
#define WATER_TYPE 5         // [0 1 2 3 4 5]
#define BRINE_STYLE 1        // [1 2]
#define WATER_ABSORPTION_SCALE 1.0 // [0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define WATER_OPACITY 0.55   // [0.3 0.4 0.5 0.55 0.6 0.7 0.8]
#define WAVE_STRENGTH 1.0    // [0.0 0.25 0.5 0.75 1.0 1.5 2.0]
#define WAVE_SPEED 1.0       // [0.25 0.5 1.0 1.5 2.0]
#define SSR_STEPS 24         // [12 16 24 32 48]

// ---------- Cherenkov ----------
#define CHERENKOV_STRENGTH 0.8   // [0.2 0.4 0.6 0.8 1.0 1.5 2.0 3.0]
#define CHERENKOV_SPEED 2.0      // [0.0 0.5 1.0 2.0 3.0 5.0]
#define CHERENKOV_WATER_BOOST 1.3 // [1.0 1.15 1.3 1.5 2.0 2.5]

// ---------- Criaturas ----------
#define SLIME_TRANSLUCENT        // slime como uma célula: membrana translúcida, miolo visível
#define METEOR_GLOW 1.5   // [0.0 0.5 1.0 1.5 2.0 3.0]  brilho do meteoro do Elementar
#define ROCKET_GLOW 1.0   // [0.0 0.5 1.0 1.5 2.0]  brilho das partes de cor de chama do foguete
#define EXOTIC_GLOW 1.0   // [0.0 0.5 1.0 1.5 2.0]  brilho do escudo magnético e do reator de aniquilação
#define PLASMA_GLOW 1.5   // [0.0 0.5 1.0 1.5 2.0 3.0]  brilho do plasma no anel do Tokamak
#define FICTION_GLOW 1.5   // [0.0 0.5 1.0 1.5 2.0 3.0]  brilho do Assimilador de Matéria, da Placa de Teleporte e das Âncoras de Esmeralda
#define LAMP_GLOW 1.0      // [0.0 0.5 1.0 1.5 2.0 3.0]  brilho das lâmpadas elétricas, pontos quânticos, luzinhas da estufa e do Quadro de Luz e da tela do Computador de Voo
#define SEPARATOR_GLOW 1.5 // [0.0 0.5 1.0 1.5 2.0 3.0]  brilho da janela da tocha de plasma do Separador Elementar
#define BOLT_GLOW 1.5     // [0.0 0.5 1.0 1.5 2.0 3.0]  brilho das bolas de plasma de fusão e de antimatéria em voo
#define MUZZLE_GLOW 2.0   // [0.0 1.0 1.5 2.0 3.0 4.0]  brilho do clarão do tiro das armas de fogo
#define PROJECTILE_LIGHT  // as bolas de plasma e de antimatéria iluminam o lugar enquanto voam (precisa da luz colorida)
#define PROJECTILE_LIGHT_STRENGTH 1.0 // [0.5 0.75 1.0 1.5 2.0]  força dessa luz
#define CREATURE_LIGHT // a lâmpada do Mineiro Perdido e os bichos que brilham de Europa e Encélado iluminam o lugar (precisa da luz colorida)
#define ANNIHILATION_FLASH // clarão curto quando a bola de antimatéria aniquila (precisa da luz colorida)
#define SLIME_OPACITY 0.30 // [0.15 0.20 0.30 0.40 0.50 0.65]  opacidade da membrana de frente (a borda é mais densa)
// mesma cor do mod (radiation.json: 70,140,255), em linear
#define CHERENKOV_COLOR vec3(0.061, 0.262, 1.0)

// ---------- Lua (dimensão do Elementar, sem atmosfera) ----------
#define MOON_EARTHSHINE 1.0     // [0.0 0.5 1.0 2.0 4.0]  luz azulada fraca que vem da Terra (aparece nas sombras)
#define MOON_SHADOW_FILL 1.0    // [0.0 0.5 1.0 2.0 4.0]  luz que clareia as sombras na Lua (1 = quase pretas)
#define MOON_SUN_BOOST 1.15     // [1.0 1.15 1.3 1.5]  o sol sem atmosfera é mais forte e mais branco
#define ORBIT_EARTHSHINE 1.0    // [0.0 0.5 1.0 1.5 2.0]  luz azul da Terra na órbita (1 = física: até 26% do Sol direto)
#define ORBIT_EARTH_ALBEDO vec3(0.24, 0.30, 0.44) // Terra azul uniforme, linear (P32)

// ---------- Marte (dimensão do Elementar, atmosfera fina e empoeirada) ----------
#define MARS_SUN 0.55          // [0.43 0.55 0.7 0.85 1.0]  luz do sol em relação à Terra (Marte recebe 43%)
#define MARS_FOG_DISTANCE 1.0  // [0.5 0.75 1.0 1.25 1.5]  onde começa a névoa caramelo (maior = mais longe)
#define MARS_STORMS            // tempestades de poeira: névoa marrom e grossa, sol encoberto

// ---------- Mercúrio e Vênus ----------
#define MERCURY_SUN 1.6        // [1.0 1.3 1.6 2.0 2.5]  sol de Mercúrio em relação à Terra (lá ele é 6,7 vezes mais forte)
#define MERCURY_AURORA_SUN     // o Sol segue a linha da aurora do mod (rasante perto dela, a pino no lado do dia)
#define VENUS_SUN 1.3          // [1.0 1.15 1.3 1.5 1.9]  sol de Vênus acima das nuvens (lá ele é 1,9 vez mais forte)
#define VENUS_HAZE 1.0         // [0.0 0.5 1.0 1.5 2.0]  névoa amarelada no ar de Vênus
#define VENUS_CLOUD_GLOW 1.0   // [0.0 0.5 1.0 1.5 2.0]  luz amarelada do sol refletida pelas nuvens, vinda de baixo

// ---------- Luas de Júpiter, Encélado e Titã ----------
#define JUPITER_SUN 0.35       // [0.2 0.3 0.35 0.45 0.6 0.8 1.0]  sol nas luas de Júpiter em relação à Terra (lá é 1/27)
#define JUPITER_SHINE 1.0      // [0.0 0.5 1.0 2.0 4.0]  luz alaranjada que vem de Júpiter (forte em Io, quase nada em Calisto)
#define ENCELADUS_TRUE_SUN     // a luz segue o Sol que o mod desenha (gira com o dia de Encélado); desligado: Sol parado
#define ENCELADUS_SUN 0.3      // [0.2 0.3 0.4 0.6 0.8 1.0]  sol em Encélado em relação à Terra (lá é 1/91)
#define SATURN_SHINE 1.0       // [0.0 0.5 1.0 2.0 4.0]  luz amarelada que vem de Saturno em Encélado
#define TITAN_SUN 0.3          // [0.1 0.2 0.3 0.45 0.6]  sol direto em Titã (a névoa deixa passar pouco)
#define TITAN_AMBIENT 1.0      // [0.6 0.8 1.0 1.25 1.5]  luz difusa da névoa laranja de Titã
#define TITAN_HAZE 1.0         // [0.5 0.75 1.0 1.5 2.0]  densidade da névoa de Titã (maior = horizonte mais perto)

// ---------- Gemas (sem luz própria) ----------
#define GEM_SPARKLE 1.0        // [0.0 0.5 1.0 1.5 2.0]  reflexo e cintilação das drusas, blocos e gemas na mão
#define GEM_ORE_SHINE 1.0      // [0.0 0.5 1.0 1.5]  reflexo leve nos pixels de gema dos minérios

// ---------- Fungos e lava de Io ----------
#define FUNGUS_GLOW 0.3        // [0.0 0.1 0.2 0.3 0.5 0.8]  brilho fraco da armilária, do panelo e da flor-de-coco (não ilumina nada)
#define IO_LAVA_GLOW 1.25      // [0.75 1.0 1.25 1.5 2.0]  brilho da lava de Io (mais amarela e forte que a vanilla)

// ---------- Céu e nuvens por bioma ----------
#define BIOME_SKY
#define PROCEDURAL_CLOUDS
#define DRY_SKY_VIBRANCE 1.0   // [0.0 0.25 0.5 0.75 1.0 1.25 1.5]
#define SKY_BRIGHTNESS 1.0     // [0.6 0.8 1.0 1.2 1.4]
#define CLOUD_COVERAGE 0.45    // [0.15 0.25 0.35 0.45 0.55 0.65 0.75]
#define CLOUD_OPACITY 0.95     // [0.5 0.7 0.85 0.95 1.0]
#define CLOUD_SPEED 1.0        // [0.0 0.5 1.0 2.0 4.0]
#define OVERCAST_STRENGTH 0.85 // [0.0 0.25 0.5 0.7 0.85 1.0]
#define FOG_DENSE_STRENGTH 0.8 // [0.3 0.5 0.65 0.8 1.0]
#define FOG_HUMID_STRENGTH 0.5 // [0.0 0.25 0.5 0.75 1.0]  neblina da selva

// ---------- Altitude ----------
#define CLOUD_HEIGHT 192.0   // [128.0 160.0 192.0 224.0 256.0 320.0]
#define CIRRUS_HEIGHT 420.0  // [320.0 380.0 420.0 500.0 600.0]
#define CLOUD_LAYERS 3        // [1 3] camadas de nuvens baixas (1 = mais leve)
#define CLOUD_LAYER_GAP 40.0  // [24.0 32.0 40.0 56.0 72.0] distância entre as camadas, em blocos
#define CLOUD_RAIN_DROP 40.0  // [0.0 20.0 40.0 60.0] quanto a camada de baixo desce na chuva
#define CLOUD_BIOME_SHIFT 1.0 // [0.0 0.5 1.0 1.5] camada baixa mais baixa em bioma úmido, mais alta em bioma seco
#define AERIAL_PERSPECTIVE    // véu azulado sobre o terreno visto do alto
#define SKY_HAZE 1.0         // [0.0 0.25 0.5 0.75 1.0 1.25 1.5]
#define AERIAL_STRENGTH 1.0   // [0.5 0.75 1.0 1.5 2.0]
#define ALT_START 96.0       // [64.0 80.0 96.0 112.0 128.0 160.0]
#define ALT_FULL 256.0       // [160.0 192.0 224.0 256.0 320.0 384.0]
#define ALT_SKY_DEEPEN 1.0   // [0.0 0.25 0.5 0.75 1.0 1.25 1.5]
#define ALT_FOG_CLEAR 0.7    // [0.0 0.25 0.5 0.7 0.85 1.0]
#define ALT_SUN_BOOST 0.15   // [0.0 0.05 0.1 0.15 0.2 0.3]
#define RAIN_STYLE 1        // [0 1]  0 Minecraft, 1 realista
#define RAIN_OPACITY 1.0    // [0.5 0.75 1.0 1.25 1.5]
#define RAIN_SPEED 1.0      // [0.6 0.8 1.0 1.2 1.5]
#define RAIN_SKY_DIM 0.55 // [1.0 0.8 0.65 0.55 0.45 0.35]  brilho do céu e da névoa na chuva (1 = como antes); não muda a luz ambiente
#define STORM_DARKNESS 0.65 // [0.0 0.25 0.45 0.65 0.8 0.9]  quanto o céu (e a luz ambiente) escurece na tempestade
#define SNOW_FOG 2.0        // [0.0 1.0 2.0 3.0 4.0]  quanto a neve fecha a visão a mais que a chuva
#define CLEAR_ABOVE_CLOUDS
#define HIGH_ALT_RANGE 128.0  // [64.0 96.0 128.0 160.0 192.0 256.0]
#define HIGH_ALT_DARKEN 1.0   // [0.0 0.25 0.5 0.75 1.0 1.25 1.5]

// ---------- Pós-processamento ----------
#define BLOOM_STRENGTH 1.0  // [0.0 0.25 0.5 0.75 1.0 1.5 2.0]
#define BLOOM_RADIUS 2.5    // [1.0 1.5 2.0 2.5 3.0 4.0]
#define EXPOSURE 1.0        // [0.6 0.8 1.0 1.2 1.4 1.6]
#define AA_MODE 2           // [0 1 2]  0 desligado, 1 FXAA, 2 TAA
#define TAA_SHARPEN 0.35    // [0.0 0.15 0.25 0.35 0.5 0.75 1.0]
#define TAA_BLEND 0.90      // [0.80 0.85 0.90 0.94]
#define SATURATION 0.80     // [0.50 0.60 0.70 0.75 0.80 0.85 0.90 1.00 1.10 1.20]

// luz das bolas de plasma/antimatéria: usa as mesmas imagens e o mapa 3D da luz colorida
#if defined COLORED_LIGHTS_ON && (defined PROJECTILE_LIGHT || defined CREATURE_LIGHT)
#define DYN_LIGHTS_ON
#if defined ANNIHILATION_FLASH && defined PROJECTILE_LIGHT
#define FLASH_ON
#endif
#endif

// O Iris só mostra no menu as opções liga/desliga que aparecem em algum #ifdef ou #ifndef.
// Estas só eram lidas dentro de "#if defined X && ...", então sumiam do menu e não dava para
// desligá-las (e o perfil BAIXO não conseguia desligar a luz colorida). Não tirar.
#ifdef COLORED_LIGHTS
#endif
#ifdef CREATURE_LIGHT
#endif
#ifdef PROJECTILE_LIGHT
#endif
#ifdef ANNIHILATION_FLASH
#endif
#ifdef MERCURY_AURORA_SUN
#endif
#ifdef ENCELADUS_TRUE_SUN
#endif
#ifdef CLEAR_ABOVE_CLOUDS
#endif
#ifdef WATER_REFRACTION
#endif
#ifdef SNELL_WINDOW
#endif

#endif
