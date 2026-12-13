import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:peakform_ai/coach/analysis_result.dart';
import 'package:peakform_ai/coach/coach_joint_angle.dart';
import 'package:peakform_ai/coach/exercise_analyzer.dart';
import 'package:peakform_ai/coach/feedback_manager.dart';
import 'package:peakform_ai/coach/pose_math.dart';
import 'package:peakform_ai/coach/rep_counter.dart';

class PushupAnalyzer extends ExerciseAnalyzer {
  final _reps = RangeRepCounter(travel: 16);

  @override
  bool get isStatic => false;

  @override
  void reset() {
    _reps.reset();
  }

  @override
  AnalysisResult update(Pose pose, DateTime now) {
    final side = _clearerSide(pose);
    final (shoulder, elbow, wrist, hip, knee, ankle) = _joints(side);

    final elbowAngle = _elbowAngle(pose);
    final backAngle = PoseMath.angle(pose, shoulder, hip, knee, minLikelihood: 0.3);
    final legAngle = PoseMath.angle(pose, hip, knee, ankle, minLikelihood: 0.3);

    if (elbowAngle == null) {
      return AnalysisResult(
        reps: _reps.reps,
        phase: 'Get into frame',
        poseVisible: false,
        formGood: false,
      );
    }

    _reps.update(elbowAngle);

    final legsStraight = legAngle == null || legAngle >= 150;
    final backStraight = backAngle == null || backAngle >= 145;
    final faults = [
      Fault(
        'back',
        !backStraight,
        'Keep your back straight',
        detail:
            'Your hips dropped on several reps. Keep a straight line from shoulders through heels — brace your core before you lower so your back does not sag.',
      ),
      Fault(
        'legs',
        !legsStraight,
        'Straighten your legs',
        detail:
            'Your knees bent during the set. Lock your legs long and squeeze your quads so each push-up stays a full-body plank.',
      ),
    ];

    return AnalysisResult(
      reps: _reps.reps,
      phase: _reps.isDown ? 'Down' : 'Up',
      poseVisible: true,
      formGood: legsStraight && backStraight,
      faults: faults,
      angles: [
        CoachJointAngle('Elbow', elbowAngle, elbow),
        if (backAngle != null) CoachJointAngle('Back', backAngle, hip),
        if (legAngle != null) CoachJointAngle('Leg', legAngle, knee),
      ],
    );
  }

  double? _elbowAngle(Pose pose) {
    const minimum = 0.3;
    final left = PoseMath.angle(
      pose,
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.leftElbow,
      PoseLandmarkType.leftWrist,
      minLikelihood: minimum,
    );
    final right = PoseMath.angle(
      pose,
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.rightElbow,
      PoseLandmarkType.rightWrist,
      minLikelihood: minimum,
    );
    if (left != null && right != null) return (left + right) / 2;
    return left ?? right;
  }

  BodySide _clearerSide(Pose pose) {
    final left = PoseMath.averageLikelihood(pose, const [
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.leftKnee,
    ]);
    final right = PoseMath.averageLikelihood(pose, const [
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.rightHip,
      PoseLandmarkType.rightKnee,
    ]);
    return right >= left ? BodySide.right : BodySide.left;
  }

  (
    PoseLandmarkType,
    PoseLandmarkType,
    PoseLandmarkType,
    PoseLandmarkType,
    PoseLandmarkType,
    PoseLandmarkType,
  ) _joints(BodySide side) {
    return side == BodySide.right
        ? (
            PoseLandmarkType.rightShoulder,
            PoseLandmarkType.rightElbow,
            PoseLandmarkType.rightWrist,
            PoseLandmarkType.rightHip,
            PoseLandmarkType.rightKnee,
            PoseLandmarkType.rightAnkle,
          )
        : (
            PoseLandmarkType.leftShoulder,
            PoseLandmarkType.leftElbow,
            PoseLandmarkType.leftWrist,
            PoseLandmarkType.leftHip,
            PoseLandmarkType.leftKnee,
            PoseLandmarkType.leftAnkle,
          );
  }
}
