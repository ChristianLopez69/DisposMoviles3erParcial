import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../controllers/create_report_controller.dart';

class PhotoEvidenceCard extends StatelessWidget {
  const PhotoEvidenceCard({required this.controller, super.key});

  final CreateReportController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selectedPath = controller.imagePath.value;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text('1. Foto del problema', style: AppTextStyles.title),
              const SizedBox(height: 4),
              const Text(
                'Sube o toma una foto clara para que la IA identifique el problema.',
                style: AppTextStyles.bodySecondary,
              ),
              const SizedBox(height: 14),
              _buildPreview(context, selectedPath),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: controller.isPickingImage.value
                          ? null
                          : controller.capturePhoto,
                      icon: const Icon(Icons.photo_camera_outlined, size: 20),
                      label: const Text('Cámara'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: controller.isPickingImage.value
                          ? null
                          : controller.choosePhoto,
                      icon: const Icon(Icons.photo_library_outlined, size: 20),
                      label: const Text('Galería'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.heroBlue,
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(
                    color: AppColors.heroBorder,
                    width: 1.2,
                  ),
                ),
                onPressed: selectedPath == null || controller.isAnalyzing.value
                    ? null
                    : controller.analyzeWithAi,
                icon: controller.isAnalyzing.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.titleBlue,
                        ),
                      )
                    : const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.titleBlue,
                        size: 20,
                      ),
                label: Text(
                  controller.isAnalyzing.value
                      ? 'Analizando foto...'
                      : 'Analizar foto con IA',
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildPreview(BuildContext context, String? selectedPath) {
    return Container(
      height: 205,
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selectedPath == null ? AppColors.outline : AppColors.titleBlue,
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (selectedPath != null)
            GestureDetector(
              onTap: () => _openFullScreenImage(context, selectedPath),
              child: Image.file(
                File(selectedPath),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => _placeholder(),
              ),
            )
          else
            _placeholder(),
          if (selectedPath != null)
            Positioned(
              top: 10,
              right: 10,
              child: IconButton.filled(
                tooltip: 'Quitar foto',
                onPressed: controller.removePhoto,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.background.withValues(alpha: 0.8),
                  foregroundColor: AppColors.coral,
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
              ),
            ),
          if (selectedPath != null)
            Positioned(
              bottom: 10,
              right: 10,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.fullscreen_rounded,
                        size: 16,
                        color: AppColors.textPrimary,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Tocar para ampliar',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (controller.isPickingImage.value)
            ColoredBox(
              color: AppColors.background.withValues(alpha: 0.65),
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.titleBlue),
              ),
            ),
        ],
      ),
    );
  }

  void _openFullScreenImage(BuildContext context, String imagePath) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Evidencia fotográfica'),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Image.file(
                File(imagePath),
                fit: BoxFit.contain,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.outline),
            ),
            child: const Icon(
              Icons.add_photo_alternate_outlined,
              size: 30,
              color: AppColors.titleBlue,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Sin fotografía seleccionada',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Elige cámara o galería para continuar',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary,
          ),
        ],
      ),
    );
  }
}
