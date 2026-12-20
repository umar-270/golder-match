import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/face_check.dart';

sealed class FaceEvent {}

class CameraAnswered extends FaceEvent {
  CameraAnswered({required this.allowed});
  final bool allowed;
}

class ScanStarted extends FaceEvent {}

class FaceState extends Equatable {
  const FaceState({this.allowed = false, this.denied = false, this.stage = FaceStage.ready, this.progress = 0});
  final bool allowed, denied;
  final FaceStage stage;
  final double progress;

  @override
  List<Object?> get props => [allowed, denied, stage, progress];
}

class FaceBloc extends Bloc<FaceEvent, FaceState> {
  FaceBloc(FaceCheckRepository repo) : super(const FaceState()) {
    on<CameraAnswered>((e, emit) => emit(FaceState(allowed: e.allowed, denied: !e.allowed)));
    on<ScanStarted>((e, emit) async {
      if (state.stage != FaceStage.ready) return;
      await emit.forEach(repo.run(), onData: (p) => FaceState(allowed: true, stage: p.stage, progress: p.progress));
    });
  }
}
