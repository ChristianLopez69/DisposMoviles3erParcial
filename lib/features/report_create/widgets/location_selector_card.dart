import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../controllers/create_report_controller.dart';

class LocationSelectorCard extends StatelessWidget {
  const LocationSelectorCard({required this.controller, super.key});

  final CreateReportController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text('2. Ubicación en el campus', style: AppTextStyles.title),
            const SizedBox(height: 4),
            const Text(
              'Selecciona el bloque, el piso y el ambiente exacto.',
              style: AppTextStyles.bodySecondary,
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: Obx(
                    () => DropdownButtonFormField<String>(
                      initialValue: controller.selectedBlock.value,
                      dropdownColor: AppColors.elevatedSurface,
                      decoration: const InputDecoration(
                        labelText: 'Bloque',
                        prefixIcon: Icon(Icons.apartment_rounded),
                      ),
                      items: CreateReportController.campusBlocks
                          .map(
                            (block) => DropdownMenuItem<String>(
                              value: block,
                              child: Text(block),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value != null) {
                          controller.selectedBlock.value = value;
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: controller.floorController,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Piso',
                      hintText: 'Ej. 2',
                      prefixIcon: Icon(Icons.layers_outlined),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Ingresa el piso'
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: controller.roomDetailController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Aula, baño, laboratorio o área',
                hintText: 'Ej. Aula 204, Baño, Lab. Redes...',
                prefixIcon: Icon(Icons.meeting_room_outlined),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Indica el aula, baño, laboratorio o lugar.'
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
