-- Vapore sulle ali, effetto nativo di DCS: forza e momento li decide DCS dal volo; qui aspetto e punti di nascita (genera_owv.py, dalla nostra geometria).
Presets = {
	B1B_IBS = { {
		Type = "overwingVapor", ShadingFX = "ParticleSystem2/overwingVapor.fx", UpdateFX = "ParticleSystem2/overwingVaporComp.fx", Technique = "techOverwingVapor",
		Texture = "overwingVapor.dds", TextureDetailNoise = "puffNoise.png", LODdistance = 2500,
		SpawnLocationsFile = "B-1B_IBS_vapore.owv", ParticlesCount = 700, ParticleSize = 3.0, ScaleOverAgeFactor = 2.0, VaporLengthMax = 11.0,
		AlbedoSRGB = 0.86, OpacityMax = 0.3,
		OpacityOverPower = { { 0, 0 }, { 0.1, 0 }, { 0.2, 0.03 }, { 0.35, 0.12 }, { 0.5, 0.27 }, { 0.7, 0.52 }, { 0.85, 0.76 }, { 1, 1 } },
	} },
}
