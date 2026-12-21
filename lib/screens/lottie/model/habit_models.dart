import '../../../core/constants/app_assets.dart';

class Categories {
  final String modeName;
  bool get isMini => modeName.startsWith("mini ");
  final String lottieResource;
  const Categories({required this.modeName, required this.lottieResource});

  static const defaults = [
    Categories(modeName: 'default', lottieResource: AppAssets.trophyLottie),
    Categories(modeName: 'Dev', lottieResource: AppAssets.developerLottie),
    Categories(modeName: 'med', lottieResource: AppAssets.stressLottie),
    Categories(
      modeName: 'workout',
      lottieResource: AppAssets.gymWeightLiftLottie,
    ),
    Categories(modeName: 'reading', lottieResource: AppAssets.readingLottie),
    Categories(
      modeName: 'morning',
      lottieResource: AppAssets.coffeeMorningLottie,
    ),
    Categories(modeName: 'night', lottieResource: AppAssets.aimHitLottie),
    Categories(modeName: 'mini 01', lottieResource: AppAssets.success01Lottie),
    Categories(modeName: 'mini 02', lottieResource: AppAssets.success04Lottie),
    Categories(modeName: 'mini 03', lottieResource: AppAssets.success03Lottie),
  ];
}
