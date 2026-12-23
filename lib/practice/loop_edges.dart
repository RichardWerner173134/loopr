import '../domain/models.dart';

enum LoopEdge { start, end }

const minLoopLength = Duration(milliseconds: 200);

extension LoopEdges on LoopRegion {
  bool get isTooShort => end - start < minLoopLength;

  bool isBoundTo(int markerId) =>
      startMarkerId == markerId || endMarkerId == markerId;

  Duration positionOf(LoopEdge edge) => switch (edge) {
    LoopEdge.start => start,
    LoopEdge.end => end,
  };

  int? markerIdOf(LoopEdge edge) => switch (edge) {
    LoopEdge.start => startMarkerId,
    LoopEdge.end => endMarkerId,
  };

  LoopRegion withFreeEdge(LoopEdge edge, Duration position) =>
      _withEdge(edge, position, null);

  LoopRegion withBoundEdge(LoopEdge edge, Marker marker) =>
      _withEdge(edge, marker.position, marker.id);

  LoopRegion _withEdge(LoopEdge edge, Duration position, int? markerId) =>
      switch (edge) {
        LoopEdge.start => copyWith(
          start: position,
          startMarkerId: () => markerId,
        ),
        LoopEdge.end => copyWith(end: position, endMarkerId: () => markerId),
      };

  LoopRegion releasedFrom(int markerId) => copyWith(
    startMarkerId: () => startMarkerId == markerId ? null : startMarkerId,
    endMarkerId: () => endMarkerId == markerId ? null : endMarkerId,
  );

  LoopRegion resolvedWith(Marker? Function(int? id) markerById) => copyWith(
    start: markerById(startMarkerId)?.position,
    end: markerById(endMarkerId)?.position,
  ).inOrder;

  LoopRegion get inOrder => start <= end
      ? this
      : copyWith(
          start: end,
          end: start,
          startMarkerId: () => endMarkerId,
          endMarkerId: () => startMarkerId,
        );
}
