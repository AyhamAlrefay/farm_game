import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import '../models/farm_models.dart';
import '../models/crop_type.dart';
import '../data/game_data.dart';
import '../widgets/plot_widget.dart';


class FarmGame extends StatefulWidget {
  @override
  _FarmGameState createState() => _FarmGameState();
}

class _FarmGameState extends State<FarmGame> {


  List<FarmPlot> farmPlots = initialFarmPlots.map((p) => FarmPlot(id: p['id'] as String, x: p['x'] as double, y: p['y'] as double)).toList();

  List<Crop> activeCrops = [];
  int selectedToolIndex = 0;
  int coins = 1000;
  int water = 50;
  int energy = 100;

  CropType? selectedSeed;
  String message = '';
  Timer? messageTimer;

  bool isMovingCrop = false;
  String? sourceCropId;
  bool _showToolbar = true;

  bool _isInitialViewSetup = false;

  final TransformationController _transformationController = TransformationController();
  Matrix4? _initialMatrix;

  double? _minScale;

  @override
  void initState() {
    super.initState();
    selectedSeed = tools[selectedToolIndex]['action'] == 'plant' ? seeds.first['type'] : null;
    _transformationController.addListener(_clampTransformation);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialViewSetup();
    });
  }


  void _initialViewSetup() {
    if (!mounted || context.size == null) return;

    final screenWidth = context.size!.width;
    final screenHeight = context.size!.height - kCustomHeaderHeightEstimate - (_showToolbar ? kToolbarHeightEstimate : 0.0);

    double margin = kPlotSafetyMargin * 4;

    List<FarmPlot> allElements = [
      ...farmPlots,
      ...animalBarns.map((b) => FarmPlot(id: b['id'], x: b['x'], y: b['y'])).toList()
    ];

    double houseX = 2000;
    double houseY = 100;

    double minX = allElements.map((p) => p.x).reduce(min) - margin;
    double maxX = allElements.map((p) => p.x + p.width).reduce(max) + margin;
    double minY = allElements.map((p) => p.y).reduce(min) - margin;
    double maxY = allElements.map((p) => p.y + p.height).reduce(max) + margin;

    maxX = max(maxX, houseX + kPlotWidth);
    minY = min(minY, houseY);

    minX = max(0.0, minX);
    minY = max(0.0, minY);
    maxX = min(kWorldSize, maxX);
    maxY = min(kWorldSize, maxY);


    double requiredWorldWidth = maxX - minX;
    double requiredWorldHeight = maxY - minY;

    if (requiredWorldWidth <= 0 || requiredWorldHeight <= 0) {
      requiredWorldWidth = kPlotWidth * 3;
      requiredWorldHeight = kPlotHeight * 3;
      minX = kWorldSize / 2 - requiredWorldWidth / 2;
      minY = kWorldSize / 2 - requiredWorldHeight / 2;
    }

    double scaleX = screenWidth / requiredWorldWidth;
    double scaleY = screenHeight / requiredWorldHeight;

    double initialScale = min(min(scaleX, scaleY) / 1.1, 1.0).clamp(0.15, 0.5);

    double centerX = (minX + maxX) / 2;
    double centerY = (minY + maxY) / 2;

    double translateX = screenWidth / 2 - centerX * initialScale;
    double translateY = screenHeight / 2 - centerY * initialScale;

    Matrix4 initialMatrix = Matrix4.identity()
      ..scale(initialScale)
      ..translate(translateX / initialScale, translateY / initialScale);


    double worldToScreenWidthRatio = kWorldSize / screenWidth;
    double worldToScreenHeightRatio = kWorldSize / screenHeight;
    double minScale = 1.0 / max(worldToScreenWidthRatio, worldToScreenHeightRatio);

    setState(() {
      _minScale = minScale.clamp(0.1, 0.4);
      _initialMatrix = initialMatrix;
      _transformationController.value = _initialMatrix!;
      _isInitialViewSetup = true;
    });
  }

  void _resetCamera() {
    _isInitialViewSetup = false;
    _initialViewSetup();
    _showMessage('تم إعادة تعيين المشهد. 📸');
  }

  void _clampTransformation() {
    if (!mounted || !_isInitialViewSetup || context.size == null) return;

    final matrix = _transformationController.value;
    double scale = matrix.getMaxScaleOnAxis();

    if (scale <= 0.0) return;

    final screenWidth = context.size!.width;
    final screenHeight = context.size!.height - kCustomHeaderHeightEstimate - (_showToolbar ? kToolbarHeightEstimate : 0.0);

    double currentTranslateX = matrix.entry(0, 3);
    double currentTranslateY = matrix.entry(1, 3);

    double worldVisibleWidth = kWorldSize * scale;
    double worldVisibleHeight = kWorldSize * scale;

    double minTranslateX = screenWidth - worldVisibleWidth;
    double minTranslateY = screenHeight - worldVisibleHeight;

    double maxTranslateX = 0.0;
    double maxTranslateY = 0.0;

    double clampedTranslateX;
    double clampedTranslateY;

    if (worldVisibleWidth <= screenWidth) {
      clampedTranslateX = (screenWidth - worldVisibleWidth) / 2;
    } else {
      clampedTranslateX = currentTranslateX.clamp(minTranslateX, maxTranslateX);
    }

    if (worldVisibleHeight <= screenHeight) {
      clampedTranslateY = (screenHeight - worldVisibleHeight) / 2;
    } else {
      clampedTranslateY = currentTranslateY.clamp(minTranslateY, maxTranslateY);
    }

    if (clampedTranslateX != currentTranslateX || clampedTranslateY != currentTranslateY) {
      Matrix4 newMatrix = Matrix4.copy(matrix);
      newMatrix.setEntry(0, 3, clampedTranslateX);
      newMatrix.setEntry(1, 3, clampedTranslateY);

      _transformationController.value = newMatrix;
    }
  }

  @override
  void dispose() {
    for (var crop in activeCrops) crop.dispose();
    messageTimer?.cancel();
    _transformationController.removeListener(_clampTransformation);
    _transformationController.dispose();
    super.dispose();
  }

  void _showMessage(String msg) {
    setState(() {
      message = msg;
    });
    messageTimer?.cancel();
    messageTimer = Timer(const Duration(seconds: 3), () {
      setState(() {
        message = '';
      });
    });
  }

  void _selectTool(int index) {
    final newAction = tools[index]['action'];

    if (newAction == 'refill_water') {
      _refillWater();
      return;
    }

    setState(() {
      selectedToolIndex = index;
      isMovingCrop = false;
      sourceCropId = null;

      if (newAction == 'plant') {
        selectedSeed ??= seeds.first['type'];
      } else {
        selectedSeed = null;
      }
    });
  }

  void _startMovingCrop(String cropId) {
    setState(() {
      isMovingCrop = true;
      sourceCropId = cropId;
      _showMessage('اختر خلية فارغة لوضع المحصول فيها.');
    });
  }

  void _finishMovingCrop(String targetCropId) {
    if (sourceCropId != null && sourceCropId != targetCropId) {
      setState(() {
        final sourceCropIndex = activeCrops.indexWhere((c) => c.id == sourceCropId);
        if (sourceCropIndex != -1) {
          activeCrops[sourceCropIndex].id = targetCropId;
          _showMessage('تم نقل المحصول بنجاح!');
        }
        isMovingCrop = false;
        sourceCropId = null;
      });
    }
  }

  void _handleCellTap(String plotId, int cellIndex) {

    final cropId = '$plotId\_$cellIndex';
    final crop = activeCrops.firstWhere(
          (c) => c.id == cropId,
      orElse: () => Crop(id: '', type: CropType.wheat),
    );

    bool hasCrop = crop.id != '';
    final action = tools[selectedToolIndex]['action'];

    if (action == 'move_crop') {
      if (!isMovingCrop && hasCrop) {
        _startMovingCrop(cropId);
        return;
      } else if (isMovingCrop && !hasCrop) {
        _finishMovingCrop(cropId);
        return;
      } else if (isMovingCrop && hasCrop) {
        _showMessage('الخلية الهدف مزروعة بالفعل. اختر خلية فارغة.');
        return;
      }
    } else if (action == 'plant') {
      if (!hasCrop && selectedSeed != null) {
        final price = _getSeedPrice(selectedSeed!);
        if (coins >= price) {
          _plantCrop(cropId, selectedSeed!);
        } else {
          _showMessage('لا يوجد لديك ما يكفي من 💰');
        }
      } else if (hasCrop) {
        _showMessage('هذه الخلية مزروعة بالفعل!');
      }
    } else if (action == 'water') {
      if (hasCrop && crop.needsWater && water > 0) {
        setState(() {
          water--;
          crop.water();
          _showMessage('تم سقي المحصول! 💧');
        });
      } else if (hasCrop && !crop.needsWater) {
        _showMessage('المحصول لا يحتاج إلى ماء.');
      }
    } else if (action == 'harvest') {
      if (hasCrop && crop.stage == CropStage.ready) {
        _harvestCrop(crop);
      } else if (hasCrop) {
        _showMessage('المحصول لا يزال ينمو...');
      }
    } else if (action == 'delete') {
      if (hasCrop) {
        _deleteCrop(crop);
      } else {
        _showMessage('لا يوجد شيء لحذفه.');
      }
    }
  }

  int _getSeedPrice(CropType type) {
    return seeds.firstWhere((seed) => seed['type'] == type)['price'] as int;
  }

  int _getSeedReward(CropType type) {
    return seeds.firstWhere((seed) => seed['type'] == type)['reward'] as int;
  }

  void _plantCrop(String cropId, CropType type) {
    final price = _getSeedPrice(type);

    setState(() {
      coins -= price;
      final newCrop = Crop(id: cropId, type: type);
      activeCrops.add(newCrop);
      newCrop.startGrowing(() => setState(() {}));
      _showMessage('تم زراعة ${newCrop.name} بنجاح! -${price}💰');
    });
  }

  void _harvestCrop(Crop crop) {
    final reward = _calculateReward(crop);
    setState(() {
      coins += reward;
      crop.dispose();
      activeCrops.remove(crop);
      _showMessage('تم حصاد ${crop.name}! +${reward}💰');
    });
  }


  void _deleteCrop(Crop crop) {
    setState(() {
      crop.dispose();
      activeCrops.remove(crop);
      _showMessage('تم تنظيف الأرض.');
    });
  }

  int _calculateReward(Crop crop) {
    final baseReward = _getSeedReward(crop.type);
    return (baseReward * crop.growth).toInt();
  }

  void _refillWater() {
    if (coins >= kWaterRefillCost) {
      setState(() {
        coins -= kWaterRefillCost;
        water += kWaterRefillAmount;
        _showMessage('تم تعبئة الماء! +${kWaterRefillAmount}💧 مقابل ${kWaterRefillCost}💰');
      });
    } else {
      _showMessage('لا يوجد لديك ما يكفي من 💰 لتعبئة الماء. تحتاج ${kWaterRefillCost}💰');
    }
  }

  Widget _buildDecoration(double x, double y, String icon, double size) {
    return Positioned(
      left: x,
      top: y,
      child: Text(icon, style: TextStyle(fontSize: size)),
    );
  }

  Widget _buildAnimalBarn(Map<String, dynamic> barn) {
    return Positioned(
      left: barn['x'] as double,
      top: barn['y'] as double,
      child: Container(
        width: kPlotWidth,
        height: kPlotHeight,
        decoration: BoxDecoration(
          color: const Color(0xFFD2B48C).withOpacity(0.9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.brown.shade700, width: 2),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(3, 3)),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(barn['icon'] as String, style: const TextStyle(fontSize: 60)),
              Text(barn['name'] as String, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.brown.shade900)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPath(double x, double y, double width, double height) {
    if (width <= 0.0 || height <= 0.0) return const SizedBox.shrink();

    return Positioned(
      left: x,
      top: y,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.brown.shade400.withOpacity(0.8),
          borderRadius: BorderRadius.circular(5),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2)],
        ),
      ),
    );
  }

  Widget _buildIsometricFarm() {
    double plot1CenterX = 200 + kPlotWidth / 2;
    double plot1CenterY = 150 + kPlotHeight / 2;
    double plot2CenterX = 550 + kPlotWidth / 2;
    double plot2CenterY = 300 + kPlotHeight / 2;
    double plot3CenterX = 100 + kPlotWidth / 2;
    double plot3CenterY = 550 + kPlotHeight / 2;
    double plot4CenterX = 800 + kPlotWidth / 2;
    double plot4CenterY = 700 + kPlotHeight / 2;
    double plot5CenterX = 1200 + kPlotWidth / 2;
    double plot5CenterY = 200 + kPlotHeight / 2;
    double plot6CenterX = 1500 + kPlotWidth / 2;
    double plot6CenterY = 600 + kPlotHeight / 2;
    double barn1CenterX = animalBarns[0]['x'] + kPlotWidth / 2;
    double barn1CenterY = animalBarns[0]['y'] + kPlotHeight / 2;
    double barn2CenterX = animalBarns[1]['x'] + kPlotWidth / 2;
    double barn2CenterY = animalBarns[1]['y'] + kPlotHeight / 2;
    double barn3CenterX = animalBarns[2]['x'] + kPlotWidth / 2;
    double barn3CenterY = animalBarns[2]['y'] + kPlotHeight / 2;

    double mainIntersectionX = 1750;
    double mainIntersectionY = 400;
    double houseX = 2000;
    double houseY = 100;
    double upperPathY = 275;
    double middlePathY = 600;
    double verticalPathX = 175;
    double barnPathY = 900;

    return Container(
      width: kWorldSize,
      height: kWorldSize,
      decoration: BoxDecoration(
        color: const Color(0xFF80C040),
        image: DecorationImage(
          image: NetworkImage('https://placehold.co/3000x3000/80C040/white?text=Farm+Background'),
          fit: BoxFit.cover,
          onError: (exception, stackTrace) => setState(() {}),
        ),
      ),
      child: Stack(
        children: [

          _buildPath(mainIntersectionX, houseY, kWorldSize - mainIntersectionX, 15),
          _buildPath(mainIntersectionX, houseY, 15, mainIntersectionY - houseY),

          _buildPath(plot1CenterX, upperPathY - 7.5, plot5CenterX - plot1CenterX, 15),
          _buildPath(plot3CenterX, middlePathY - 7.5, plot6CenterX - plot3CenterX, 15),

          _buildPath(verticalPathX - 7.5, plot3CenterY, 15, upperPathY - plot3CenterY),

          _buildPath(plot6CenterX + 7.5, upperPathY - 7.5, mainIntersectionX - plot6CenterX - 7.5, 15),
          _buildPath(mainIntersectionX - 7.5, upperPathY, 15, mainIntersectionY - upperPathY),

          _buildPath(plot2CenterX - 7.5, upperPathY, 15, plot2CenterY - upperPathY),
          _buildPath(plot4CenterX - 7.5, middlePathY, 15, plot4CenterY - middlePathY),
          _buildPath(plot5CenterX - 7.5, upperPathY, 15, plot5CenterY - upperPathY),
          _buildPath(plot6CenterX - 7.5, middlePathY, 15, plot6CenterY - middlePathY),

          _buildPath(verticalPathX, barnPathY - 7.5, barn3CenterX - verticalPathX, 15),

          _buildPath(verticalPathX - 7.5, middlePathY, 15, barnPathY - middlePathY),

          _buildPath(barn1CenterX - 7.5, barnPathY, 15, barn1CenterY - barnPathY),
          _buildPath(barn2CenterX - 7.5, barnPathY, 15, barn2CenterY - barnPathY),
          _buildPath(barn3CenterX - 7.5, barnPathY, 15, barn3CenterY - barnPathY),


          ...farmPlots.map((plot) => PlotWidget(
            plot: plot,
            activeCrops: activeCrops,
            selectedToolIndex: selectedToolIndex,
            isMovingCrop: isMovingCrop,
            sourceCropId: sourceCropId,
            showToolbar: _showToolbar,
            onCellTap: _handleCellTap,
            tools: tools,
          )).toList(),

          ...animalBarns.map(_buildAnimalBarn).toList(),

          _buildDecoration(houseX, houseY, '🏠', 150),
          _buildDecoration(houseX - 100, houseY + 150, '🧑‍🌾', 60),

          _buildDecoration(50, 50, '🌳', 50),
          _buildDecoration(1600, 50, '🌳', 60),
          _buildDecoration(2800, 400, '🌳', 70),
          _buildDecoration(750, 50, '🌳', 40),
          _buildDecoration(10, 800, '🌳', 30),
          _buildDecoration(2000, 800, '🌳', 60),
          _buildDecoration(2500, 1000, '🌳', 50),
          _buildDecoration(10, 200, '🌳', 50),
          _buildDecoration(300, 90, '🌳', 40),
          _buildDecoration(1800, 250, '🌳', 50),
          _buildDecoration(1000, 10, '🌳', 70),
          _buildDecoration(2500, 10, '🌳', 60),
          _buildDecoration(500, 950, '🌳', 50),
          _buildDecoration(1800, 1200, '🌳', 70),
          _buildDecoration(100, 1200, '🌳', 60),
          _buildDecoration(2000, 1300, '🌳', 55),
          _buildDecoration(2600, 200, '🌳', 45),

          _buildDecoration(2600, 50, '🏙️', 100),
          _buildDecoration(500, 1300, '⛽', 50),
        ],
      ),
    );
  }


  Widget _buildStatItem(String icon, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withOpacity(0.5), width: 1.5),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 3)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildToolsAndSeedsBar() {
    return Container(
      height: kToolbarHeightEstimate,
      padding: const EdgeInsets.only(top: 8, bottom: 8, left: 10, right: 10),
      color: const Color(0xFFEFEBE9),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: tools.length,
              itemBuilder: (context, index) {
                final tool = tools[index];
                final isSelected = tools[index]['action'] != 'refill_water' && selectedToolIndex == index;
                final isWaterTool = tools[index]['action'] == 'refill_water';

                return GestureDetector(
                  onTap: () => _selectTool(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: EdgeInsets.symmetric(horizontal: isWaterTool ? 10 : 12),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFC8E6C9) : (isWaterTool ? Colors.blue.shade50 : Colors.white),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: isSelected ? Colors.green[700]! : (isWaterTool ? Colors.blue.shade700! : Colors.grey[300]!),
                        width: isSelected ? 3 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: isSelected ? 8 : 2,
                          offset: Offset(0, isSelected ? 4 : 1),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '${tool['icon']} ${tool['name']}',
                        style: TextStyle(
                          fontSize: isWaterTool ? 12 : 14,
                          fontWeight: FontWeight.bold,
                          color: isWaterTool ? Colors.blue.shade900 : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          if (tools[selectedToolIndex]['action'] == 'plant')
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: GridView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.zero,
                  itemCount: seeds.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 1,
                    mainAxisSpacing: 5,
                    childAspectRatio: 0.8,
                  ),
                  itemBuilder: (context, index) {
                    final seed = seeds[index];
                    final isSelected = selectedSeed == seed['type'];

                    return GestureDetector(
                      onTap: () => setState(() => selectedSeed = seed['type'] as CropType),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFFFF9C4) : Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: isSelected ? Colors.amber[700]! : Colors.grey[300]!,
                            width: isSelected ? 3 : 1,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  Text(seed['name'], style: const TextStyle(fontSize: 11)),
                                  Text(seed['icon'], style: const TextStyle(fontSize: 25)),
                                ],

                              ),
                              Text('${seed['price']} 💰', style: const TextStyle(fontSize: 9, color: Colors.grey)),

                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageOverlay() {
    if (message.isEmpty) return const SizedBox.shrink();

    return Positioned(
      top: MediaQuery.of(context).padding.top + 70,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(color: Colors.black45, blurRadius: 10),
            ],
          ),
          child: Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Stack(
          children: [
            Column(
              children: [
                Container(
                  width: MediaQuery.of(context).size.width,
                  // height: kCustomHeaderHeightEstimate,
                  padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 5, bottom: 15, left: 10, right: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withOpacity(0.9),
                    // borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 10),
                    ],
                  ),
                  child: Column(
                    // mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 10,
                    children: [
                      const Text(
                        'جنّتي الصغيرة',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildStatItem('💰', '$coins', Colors.amber),
                          const SizedBox(width: 8),
                          _buildStatItem('💧', '$water', Colors.blue),
                          const SizedBox(width: 8),
                          _buildStatItem('⚡', '$energy', Colors.orange),
                        ],
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: Container(
                    color: const Color(0xFF80C040),
                    child: InteractiveViewer(
                      transformationController: _transformationController,
                      boundaryMargin: EdgeInsets.all(0.0),
                      minScale: _minScale ?? 0.1,
                      maxScale: 2.5,
                      constrained: false,
                      child: _buildIsometricFarm(),
                    ),
                  ),
                ),

                AnimatedCrossFade(
                  firstChild: const SizedBox(height: 0),
                  secondChild: _buildToolsAndSeedsBar(),
                  crossFadeState: _showToolbar ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 300),
                ),
              ],
            ),

            _buildMessageOverlay(),
          ],
        ),
      ),

      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: _showToolbar ? kToolbarHeightEstimate + 10 : 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            FloatingActionButton(
              heroTag: 'resetCamera',
              onPressed: _resetCamera,
              backgroundColor: Colors.blue.shade400,
              mini: true,
              child: const Icon(Icons.zoom_out_map, color: Colors.white),
            ),
            const SizedBox(height: 10),

            FloatingActionButton(
              heroTag: 'toolbarToggle',
              onPressed: () {
                setState(() {
                  _showToolbar = !_showToolbar;
                });
                _isInitialViewSetup = false;
                _initialViewSetup();
              },
              backgroundColor: _showToolbar ? Colors.red.shade400 : Colors.green.shade400,
              child: Icon(_showToolbar ? Icons.close : Icons.build_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}