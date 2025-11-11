import 'package:flutter/material.dart';
import '../models/farm_models.dart';
import '../models/crop_type.dart';
import '../data/game_data.dart';

class PlotWidget extends StatelessWidget {
  final FarmPlot plot;
  final List<Crop> activeCrops;
  final int selectedToolIndex;
  final bool isMovingCrop;
  final String? sourceCropId;
  final bool showToolbar;
  final Function(String plotId, int cellIndex) onCellTap;
  final List<Map<String, dynamic>> tools;

  const PlotWidget({
    required this.plot,
    required this.activeCrops,
    required this.selectedToolIndex,
    required this.isMovingCrop,
    this.sourceCropId,
    required this.showToolbar,
    required this.onCellTap,
    required this.tools,
    super.key,
  });

  Widget _buildPlotField() {
    Color borderColor = Colors.brown.shade600;

    return Container(
      width: plot.width,
      height: plot.height,
      decoration: BoxDecoration(
        color: const Color(0xFFC7B198),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(3, 3)),
        ],
      ),
      child: GridView.builder(
        padding: EdgeInsets.zero,
        itemCount: 9,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 1,
          crossAxisSpacing: 1,
        ),
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          return _buildCropCell(plot.id, index);
        },
      ),
    );
  }

  Widget _buildCropCell(String plotId, int cellIndex) {
    final cropId = '$plotId\_$cellIndex';
    final crop = activeCrops.firstWhere(
          (c) => c.id == cropId,
      orElse: () => Crop(id: '', type: CropType.wheat),
    );
    final hasCrop = crop.id != '';
    final action = tools[selectedToolIndex]['action'];

    Color borderColor = Colors.brown.shade300;
    if (action == 'plant' && !hasCrop && showToolbar) {
      borderColor = Colors.yellow.shade400;
    } else if (action == 'harvest' && hasCrop && crop.stage == CropStage.ready && showToolbar) {
      borderColor = Colors.orange.shade400;
    } else if (isMovingCrop && !hasCrop) {
      borderColor = Colors.blue.shade300;
    } else if (isMovingCrop && hasCrop && cropId == sourceCropId) {
      borderColor = Colors.red.shade700;
    }

    return GestureDetector(
      onTap: () => onCellTap(plotId, cellIndex),
      child: Container(
        decoration: BoxDecoration(
          color: hasCrop ? Colors.brown.shade500 : const Color(0xFFD2B48C),
          border: Border.all(color: borderColor, width: 1.0),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (hasCrop)
              Image.network(
                crop.imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Text(crop.icon, style: const TextStyle(fontSize: 20));
                },
              )
            else
              Text(
                  (isMovingCrop) ? '🎯' : '+',
                  style: TextStyle(color: Colors.brown.shade800, fontSize: 16)
              ),

            if (hasCrop && crop.needsWater)
              const Positioned(
                top: 0,
                right: 0,
                child: Text('💧', style: TextStyle(fontSize: 14)),
              ),

            if (hasCrop && crop.stage != CropStage.ready)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  value: crop.growth,
                  backgroundColor: Colors.white70,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
                  minHeight: 3,
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: plot.x,
      top: plot.y,
      child: _buildPlotField(),
    );
  }
}