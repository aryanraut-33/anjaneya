# Anjaneya Android Companion (`mobile/`)

Flutter companion app targeting **Motorola G54 5G** (`Gemma 4 E2B` `.litertlm` local inference).

## Verification Commands
```bash
cd mobile
flutter analyze
flutter test
```

## On-Device Gemma 4 E2B Benchmark (`Moto G54 5G`)
1. When connected on a network with `pub.dev` access, install `flutter_gemma` + `flutter_gemma_litertlm` (`FlutterGemma.initialize(inferenceEngines: [LiteRtLmEngine()])` -> `FlutterGemma.installModel(modelType: ModelType.gemma4, fileType: ModelFileType.litertlm).fromFile(path).install()`).
2. Push your local `gemma-4-E2B-it.litertlm` model over USB ADB:
   ```bash
   adb push gemma-4-E2B-it.litertlm /data/local/tmp/gemma-4-E2B-it.litertlm
   ```
3. Launch the app (`flutter run`), toggle **Use Native Gemma 4 E2B Engine**, select the `.litertlm` file, and tap **RUN 20-PHRASE TEST** to verify `>= 19 / 20` pass in `<= 30s`.
