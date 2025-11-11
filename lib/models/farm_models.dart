import 'dart:async';
import 'dart:math';
import 'crop_type.dart';
import '../data/game_data.dart';

class FarmPlot {
  String id;
  double x, y;
  final double width = kPlotWidth;
  final double height = kPlotHeight;

  FarmPlot({required this.id, required this.x, required this.y});
}

class Crop {
  String id;
  CropType type;
  CropStage stage;
  double growth;
  Timer? timer;
  bool needsWater = false;
  final double requiredGrowthRate;

  Crop({
    required this.id,
    required this.type,
    this.stage = CropStage.seed,
    this.growth = 0.0,
  }) : requiredGrowthRate = _getGrowthRate(type);


  static double _getGrowthRate(CropType type) {
    switch (type) {
      case CropType.wheat: return 0.03;
      case CropType.corn: return 0.02;
      case CropType.carrots: return 0.025;
      case CropType.strawberry: return 0.015;
      case CropType.tomato: return 0.01;
      case CropType.watermelon: return 0.008;
      case CropType.pumpkin: return 0.005;
      case CropType.apple: return 0.004;
    }
  }

  void startGrowing(Function onUpdate) {
    timer = Timer.periodic(Duration(seconds: 1), (timer) {
      growth += requiredGrowthRate;

      if (growth > 0.1 && Random().nextDouble() > 0.90) {
        needsWater = true;
      }

      if (growth >= 1.0) {
        stage = CropStage.ready;
        timer.cancel();
      } else if (growth >= 0.3) {
        stage = CropStage.growing;
      }
      onUpdate();
    });
  }

  void water() {
    needsWater = false;

    growth = min(1.0, growth + requiredGrowthRate * 5);
  }

  void dispose() {
    timer?.cancel();
  }

  String get name {
    switch (type) {
      case CropType.wheat: return 'قمح';
      case CropType.corn: return 'ذرة';
      case CropType.carrots: return 'جزر';
      case CropType.strawberry: return 'فراولة';
      case CropType.tomato: return 'طماطم';
      case CropType.watermelon: return 'بطيخ';
      case CropType.pumpkin: return 'قرع';
      case CropType.apple: return 'تفاح';
    }
  }

  String get icon {
    switch (type) {
      case CropType.wheat:
        return stage == CropStage.ready ? '🌾' : (stage == CropStage.seed ? '🌱' : '🌿');
      case CropType.corn:
        return stage == CropStage.ready ? '🌽' : (stage == CropStage.seed ? '🌱' : '🍃');
      case CropType.carrots:
        return stage == CropStage.ready ? '🥕' : (stage == CropStage.seed ? '🌱' : '🥬');
      case CropType.strawberry:
        return stage == CropStage.ready ? '🍓' : (stage == CropStage.seed ? '🌱' : '🌿');
      case CropType.tomato:
        return stage == CropStage.ready ? '🍅' : (stage == CropStage.seed ? '🌱' : '🍃');
      case CropType.watermelon:
        return stage == CropStage.ready ? '🍉' : (stage == CropStage.seed ? '🌱' : '🍃');
      case CropType.pumpkin:
        return stage == CropStage.ready ? '🎃' : (stage == CropStage.seed ? '🌱' : '🌿');
      case CropType.apple:
        return stage == CropStage.ready ? '🍎' : (stage == CropStage.seed ? '🌱' : '🍀');
    }
  }


  String get imageUrl {
    String readyColor;
    String growColor;
    switch (type) {
      case CropType.wheat: readyColor = 'F5C95D'; growColor = '8BC34A'; break;
      case CropType.corn: readyColor = 'FFD700'; growColor = '6B8E23'; break;
      case CropType.carrots: readyColor = 'FF8C00'; growColor = '9ACD32'; break;
      case CropType.strawberry: readyColor = 'E74C3C'; growColor = '7DAB5F'; break;
      case CropType.tomato: readyColor = 'E74C3C'; growColor = '7DAB5F'; break;
      case CropType.watermelon: readyColor = '27AE60'; growColor = '7DAB5F'; break;
      case CropType.pumpkin: readyColor = 'F39C12'; growColor = '7DAB5F'; break;
      case CropType.apple: readyColor = '1ABC9C'; growColor = '7DAB5F'; break;
    }
    if (stage == CropStage.seed) return 'https://placehold.co/60x60/B7410E/white?text=${name}_Seed';
    return stage == CropStage.ready
        ? 'https://placehold.co/60x60/$readyColor/000?text=${name}_Ready'
        : 'https://placehold.co/60x60/$growColor/000?text=${name}_Grow';
  }
}