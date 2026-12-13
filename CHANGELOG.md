# Fiat Lux 1.0.0-beta.4

- Fixed a light that followed the player (seen inside the orbit station). Because Iris could not see the "Coloured light" switch, it never created the 3D block map and the plasma-ball light list, but the lighting code still read them. The empty slots read as plasma balls stuck to the camera, and the earthshine rays found no walls. The lighting now checks that these maps really exist before using them (and the switch is visible again).
- Shader options menu: eight on/off options were missing (Iris only lists switches it sees in an #ifdef): "Coloured light", "Plasma balls give light", "Annihilation flash", Mercury's dawn-line Sun, Enceladus's true Sun, clear sky above the clouds, water refraction and the Snell window. They are back, and the BAIXO profile now really turns coloured light off.
- Earth orbit (Elementar 3.103.2, P33): the hull of the space station now casts its shadow inside. Iris picks which faces and sections go into the shadow map by its own Sun, which pointed elsewhere; the orbit folder now uses sunPathRotation 51.92 and the mod a fixed_time of 813, so Iris's Sun and the orbit Sun S are the same direction. The orbit Sun no longer creeps round in 365 days (the mod changed the same way).
- Earth orbit: the faces that point down no longer get the "ground bounce" of sunlight (it was meant to be off in orbit since P32, but the line came after the ambient sum and did nothing). Inside the station the undersides of things, the ceiling and the player model stay dark.
- The Moon (Elementar 3.64, dimension `periodic_elements:moon`) has its own programs: no air, so the sky is black even by day, with the stars, Sun and Earth drawn by the mod; no sky scattering, distance fog, clouds, rain or snow. The Sun is white and strong, shadows are sharp and almost black, and a faint bluish earthshine comes from the Earth in the northern sky. New "Elementar" screen with Moon sunlight, shadow fill and earthshine sliders.
- Mars (Elementar 3.66, `periodic_elements:mars`) has its own programs: butterscotch daytime sky and a blue glow around the Sun at sunset (the mod's sky shows through), butterscotch dust haze that starts farther away than on Earth, weaker and warmer sunlight, soft shadows, no clouds or rain. During dust storms the haze turns brown and thick and the Sun fades. New Mars sliders on the "Elementar" screen.
- Mercury (Elementar 3.68): airless like the Moon, with a very strong white Sun that follows the mod's dawn line: low and grazing near it, overhead on the day side, no sunlight on the night side. Cast shadows are exact only near the dawn line.
- Venus (Elementar 3.68): pale yellow sky, light yellowish haze, strong but diffuse sun, soft shadows, yellowish light reflected up from the clouds, and the acid cloud blocks look like frosted glass (matched to the final texture, alpha about 115), with thick fog when the camera is inside the cloud layer. No moon, faint stars.
- New light kinds from Elementar 3.67: the Magnetic Shield glows aurora green (with a slow pulse on its texture) and the lit Annihilation Reactor glows a hard bluish white; both light their surroundings.
- Elementar 3.65: lava tubes on the Moon stay dark, with no fog. KREEP basalt is too weakly radioactive to glow, as in the mod.
- Fusion plasma: a lit Tokamak (`vacuum_vessel` and `tokamak` with `lit=true`) glows pink-violet (Balmer lines) and lights its surroundings with that colour. New "Fusion plasma glow" slider.
- Elementar meteors glow yellowish white, and bright flame-coloured parts of a flying rocket glow orange (painted parts such as the kerosene engine's turbopump do not). New sliders.
- Elementar's life support panel lights up like other machine indicator lamps.
- Jupiter's moons (Elementar 3.72: Io, Europa, Ganymede, Callisto): airless like the Moon, with a weak, slightly cool Sun (Jupiter is 5 times farther from the Sun), Jupiter drawn by the mod in the northern sky and a faint orange light from it (strong on Io, almost none on Callisto). Europa's ocean under the ice is dark: no sunlight 30 blocks down.
- Io lava (new light kind `silicate_lava`): yellower and brighter than vanilla lava, the whole surface glows, and it lights its surroundings yellow. The Io lava bucket lights up in the hand.
- Enceladus (Elementar 3.73, 3.74.2): airless, very weak white Sun that follows the Sun the mod draws (one Enceladus day is about 27 minutes; low near the south pole; night when it sets; option "Sun follows the mod's sky"), a faint yellowish light from Saturn whose height follows the latitude, and the white ice does not blow out. Dark ocean under the ice.
- Titan (Elementar 3.73): thick orange tholin haze instead of a sky (no stars, no Sun disc, no clouds), weak and mostly diffuse light with very soft shadows, methane rain with slow, short drops, and methane (dark tea) and ethane (honey) seas with waves, reflections and brown underwater fog.
- Glowing fungi (Elementar 3.69 to 3.71): honey fungus, bitter oyster and coconut flower have a faint green foxfire only visible in the dark; it lights nothing. Honey fungus and coconut flower sway in the wind.
- Gems (Elementar 3.77 and 3.78): gem clusters and translucent gem blocks reflect and sparkle in their own colour, opaque gem blocks have a polished-stone sheen, opal and moonstone show a play of colour, gem ores shine only on their coloured gem pixels, and rough and cut gems sparkle in the hand. Gems give off no light: in total darkness they stay dark. New "Gem sparkle" and "Gem ore shine" sliders.
- Elementar 3.79: the lit Verneuil furnace glows white-hot and the lit hydrothermal autoclave lights up like other machine indicator lamps. Synthetic gems (ruby, sapphire, quartz, emerald, cubic zirconia, moissanite) and the new cut gems sparkle in the hand like natural ones. Sapphire glass looks like ordinary glass.
- Elementar 3.88 plasma weapons: the fusion plasma ball glows golden orange and the antimatter ball magenta violet, with bloom and no shadow. With Coloured light on they light their surroundings while flying (8 and 12 blocks, the light does not pass through solid blocks), and an antimatter ball that annihilates gives a short bluish-white flash over 16 blocks. New options "Plasma balls cast light", "Plasma ball light strength" and "Annihilation flash" on the Coloured light screen, and "Plasma and antimatter ball glow" on the Elementar screen.
- Elementar 3.84 firearms: the muzzle flash glows strong yellowish white with bloom for its 0.1 s and, with Coloured light on, lights 6 blocks in orange yellow. New "Muzzle flash glow" slider. An antimatter ball that simply expires after 200 ticks no longer gives an annihilation flash.
- Elementar 3.89: a working Element Separator (`element_separator` with `lit=true`, new light kind `separator_plasma`) glows bluish white only in its plasma torch window, with a slight fast flicker, and lights its surroundings bluish white. New "Element Separator glow" slider.
- Elementar 3.90 to 3.92: three new light kinds. A working Matter Assimilator (`assembly_field`) glows cyan white in its window with a slow shimmer, a ready Teleport Pad (`teleport_field`) glows violet in the rings and centre of its top with a slow breathing pulse, and switched-on Emerald Anchors (`emerald_anchor`, all three sizes) glow soft green in their runes and veins, pulsing with the turning gem. Each lights its surroundings in its colour. New "Assimilator, teleport and anchor glow" slider.
- Elementar 3.93: the status lights of a Domed Greenhouse light their surroundings green, red or yellow by state (`greenhouse_base` with `lamp=`), and the small lamps the greenhouse draws glow.
- Elementar 3.98 electric lighting: carbon bulb (orange, ~2000 K), tungsten bulb (warm white), fluorescent light (cool, slightly green-blue) and LED panel (neutral white) each light in their own colour. Only the lit glass, tube or panel glows; the filament is the bright hot spot of a bulb and the tube glows evenly. The Breaker Panel status light is a faint green or yellow light.
- Elementar 3.102: the 16 Quantum Dot Lamps light in pure, saturated colours (a room lit only by the red one is really red); only the lit face glows.
- Elementar 3.103: a working Nanorepair Station glows silver blue in its round window, each dot of the swarm twinkling on its own, and lights its surroundings. The Flight Computer screen glows faintly cold blue.
- Earth orbit (Elementar 3.101, `periodic_elements:orbit`): airless like the Moon, but sunlight and the shadow map follow the mod's real Sun (almost still among the stars) instead of the vanilla day cycle, and the Earth below sends a diffuse blue light (uniform blue Earth, Bond albedo 0.30) that depends on how much of the Earth seen from the station is sunlit: up to about 26% of sunlight on faces turned to the Earth, none in the Earth's shadow, where it is really dark. Indoors it only comes through the windows. New "Earthshine in orbit" and "Electric lamp glow" sliders.
- Orbit: the Earth's light only reaches what has a clear path to the Earth (checked through the coloured light block map; glass lets it through). Before, it followed the sky light, which falls straight through the station windows and spread inside like a lamp around the player.
- New sliders on the "Elementar" screen for all of the above. Coloured light IDs regenerated from the mod's lights.json (144 entries).

# Fiat Lux 1.0.0-beta.3

- Ice: water under ice no longer shows waves, and the ice surface has subtle frost and cracks, seen in its faint reflection and sun glint. New "Ice surface texture" slider.
- In rain the sky and distance fog are darker, so far hills no longer look whiter than the clouds; ambient light is unchanged. New "Rain sky and fog brightness" slider.
- Fixed distant tree tops flickering: shadow bias now follows the shadow texel size, leaves are offset toward the light, and wind fades out beyond ~60 blocks.
- Thunderstorms are darker than plain rain: the top of the sky darkens most and a lighter band stays near the horizon; ambient light drops with it. New "Storm darkness" slider.
- Slimes look like a cell: the outer layer is a translucent membrane (thin in front, denser at the edges) with the core, eyes and mouth visible inside, and it casts only a faint shadow. New "Creatures" screen with an on/off switch and a membrane opacity slider. Works with any anti-aliasing.

# Fiat Lux 1.0.0-beta.2

- Rain, snow and thunderstorms now block direct sunlight and moonlight: no sun shadows, no sun/moon discs or halo, and no sun or moon reflections on water while the sky is overcast.
- Less fog in jungles (new, lighter jungle fog; option "Jungle fog" under Sky).
- Menu fully translated: English and Portuguese, with a tooltip on every option.

# Fiat Lux 1.0.0-beta.1

First public release (beta). Iris shaderpack for Minecraft 1.21.1, made for the Elementar mod but works in any world.
Requires Iris 1.8+ and Sodium 0.6. Coloured light needs OpenGL 4.3. Tested on NVIDIA; AMD and Intel not yet tested.

- Sun and moon shadows (coloured through glass), sky-tinted ambient light, flickering block light, bloom.
- Per-lamp coloured light for Elementar lamps (low-pressure sodium, LED, carbide, tritium, electric arc).
- Water by liquid and biome, depth absorption, waves, reflection, refraction and Snell's window.
- Biome skies, three cloud layers, realistic rain and snow, foliage in the wind.
- Cherenkov glow on Elementar's radioactive blocks and items.
- FXAA or TAA; LOW / MEDIUM / HIGH profiles.
