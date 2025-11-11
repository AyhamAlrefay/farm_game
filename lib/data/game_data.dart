import '../models/crop_type.dart';

const double kWorldSize = 3000.0;
const double kPlotSize = 250.0;
const double kPlotWidth = kPlotSize;
const double kPlotHeight = kPlotSize;

const int kWaterRefillCost = 20;
const int kWaterRefillAmount = 10;

const double kPlotSafetyMargin = 20.0;

const double kCustomHeaderHeightEstimate = 90.0;
const double kToolbarHeightEstimate = 140.0;

final List<Map<String, dynamic>> tools = [
  {'icon': '🚜', 'name': 'زراعة', 'action': 'plant'},
  {'icon': '💧', 'name': 'سقي', 'action': 'water'},
  {'icon': '🧺', 'name': 'حصاد', 'action': 'harvest'},
  {'icon': '🧹', 'name': 'تنظيف', 'action': 'delete'},
  {'icon': '🔄', 'name': 'نقل محصول', 'action': 'move_crop'},
  {'icon': '💦', 'name': 'تعبئة ماء', 'action': 'refill_water'},
];

final List<Map<String, dynamic>> seeds = [
  {'type': CropType.wheat, 'icon': '🌾', 'name': 'قمح', 'price': 10, 'reward': 50},
  {'type': CropType.carrots, 'icon': '🥕', 'name': 'جزر', 'price': 15, 'reward': 60},
  {'type': CropType.corn, 'icon': '🌽', 'name': 'ذرة', 'price': 20, 'reward': 80},
  {'type': CropType.strawberry, 'icon': '🍓', 'name': 'فراولة', 'price': 30, 'reward': 120},
  {'type': CropType.tomato, 'icon': '🍅', 'name': 'طماطم', 'price': 40, 'reward': 160},
  {'type': CropType.watermelon, 'icon': '🍉', 'name': 'بطيخ', 'price': 50, 'reward': 200},
  {'type': CropType.pumpkin, 'icon': '🎃', 'name': 'قرع', 'price': 80, 'reward': 350},
  {'type': CropType.apple, 'icon': '🍎', 'name': 'تفاح', 'price': 100, 'reward': 500},
];

final List<Map<String, dynamic>> initialFarmPlots = [
  {'id': 'plot1', 'x': 200.0, 'y': 150.0},
  {'id': 'plot2', 'x': 550.0, 'y': 300.0},
  {'id': 'plot3', 'x': 100.0, 'y': 550.0},
  {'id': 'plot4', 'x': 800.0, 'y': 700.0},
  {'id': 'plot5', 'x': 1200.0, 'y': 200.0},
  {'id': 'plot6', 'x': 1500.0, 'y': 600.0},
];

final List<Map<String, dynamic>> animalBarns = [
  {'id': 'barn_cow', 'icon': '🐄', 'name': 'حظيرة البقر', 'x': 200.0, 'y': 1000.0},
  {'id': 'barn_chicken', 'icon': '🐔', 'name': 'حظيرة الدجاج', 'x': 800.0, 'y': 1100.0},
  {'id': 'barn_sheep', 'icon': '🐑', 'name': 'حظيرة الغنم', 'x': 1400.0, 'y': 1050.0},
];