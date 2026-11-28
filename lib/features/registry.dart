// 기능 등록부 — 멍냥캐슬은 반려동물 하나 (안의 칸은 lib/features/pet/hub.dart)
import '../core/feature.dart';
import '../core/remote.dart';
import 'pet/feature.dart';

final List<Feature> allFeatures = [PetFeature()];

List<Feature> get features => [for (final f in allFeatures) if (!remoteOff(f.id)) f];

Feature? featureById(String id) => features.where((f) => f.id == id).firstOrNull;
