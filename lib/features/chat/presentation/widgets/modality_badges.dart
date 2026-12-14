import 'package:flutter/material.dart';

import '../../domain/entities/model_modality.dart';

/// Ícones das entradas que o modelo aceita além de texto.
class ModalityBadges extends StatelessWidget {
  const ModalityBadges({required this.modalities, super.key});

  final Set<ModelModality> modalities;

  static const _order = [
    ModelModality.image,
    ModelModality.video,
    ModelModality.audio,
    ModelModality.file,
  ];

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.tertiary;
    final extras = _order.where(modalities.contains).toList();
    if (extras.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final modality in extras)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Tooltip(
              message: 'Aceita ${modalityLabel(modality)}',
              child: Icon(_icon(modality), size: 16, color: color),
            ),
          ),
      ],
    );
  }

  static IconData _icon(ModelModality modality) => switch (modality) {
    ModelModality.text => Icons.notes,
    ModelModality.image => Icons.image_outlined,
    ModelModality.video => Icons.videocam_outlined,
    ModelModality.audio => Icons.mic_none,
    ModelModality.file => Icons.attach_file,
  };
}

String modalityLabel(ModelModality modality) => switch (modality) {
  ModelModality.text => 'texto',
  ModelModality.image => 'imagem',
  ModelModality.video => 'vídeo',
  ModelModality.audio => 'áudio',
  ModelModality.file => 'arquivo',
};
