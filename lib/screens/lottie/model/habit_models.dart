class Categories {
  final String modeName;
  bool get isMini => modeName.startsWith("mini ");
  final String lottieResource;
  Categories({required this.modeName, required this.lottieResource});
}
