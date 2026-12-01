import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/home_constants.dart';
import '../controllers/home_controller.dart';

/// FR-04 — category navigation (Stay / House Boat / Adventure). The selected
/// category sits on a brand-tinted chip that fades to white.
class CategorySelector extends StatelessWidget {
  const CategorySelector({required this.controller, super.key});

  final HomeController controller;

  /// Artwork per category, in [HomeController.categories] order:
  /// Stay, House Boat, Adventure.
  static const _artwork = <String>[
    'assets/images/categories/stay.png',
    'assets/images/categories/houseboat.png',
    'assets/images/categories/adventure.png',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: HomeSizes.categoryHeight,
      child: Obx(() {
        final selected = controller.selectedCategory.value;
        return Row(
          children: [
            for (var index = 0; index < controller.categories.length; index++)
              Expanded(
                child: _CategoryItem(
                  artwork: _artwork[index],
                  label: controller.categories[index],
                  isActive: selected == index,
                  onTap: () => controller.selectCategory(index),
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _CategoryItem extends StatelessWidget {
  const _CategoryItem({
    required this.artwork,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String artwork;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Fixed height, flexible width: the houseboat is wider than the
        // balloon and the bed, and keeps its shape.
        SizedBox(
          height: HomeSizes.categoryIconSize,
          width: HomeSizes.categoryIconSize * 1.6,
          child: Image.asset(
            artwork,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            // The label beside it already names the category.
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(height: HomeSizes.categoryIconToLabel),
        isActive
            ? ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: HomeGradients.prime.createShader,
                child: Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: HomeStyle.categoryActive,
                ),
              )
            : Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: HomeStyle.categoryInactive,
              ),
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: isActive
          ? DecoratedBox(
              decoration: BoxDecoration(
                gradient: HomeGradients.categoryBrand,
                borderRadius: BorderRadius.circular(HomeSizes.categoryRadius),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: HomeGradients.categoryWhiteFade(),
                  borderRadius: BorderRadius.circular(HomeSizes.categoryRadius),
                ),
                child: Center(child: content),
              ),
            )
          : Center(child: content),
    );
  }
}
