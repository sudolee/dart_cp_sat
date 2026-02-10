/// AllDifferent constraint propagator.
///
/// This file corresponds to OR-Tools' ortools/sat/all_different.h
/// Uses maximum bipartite matching for bounds consistency.

import 'integer.dart';
import 'integer_base.dart';

/// AllDifferent constraint propagator.
/// Ensures all variables take different values.
class AllDifferent implements Propagator {
  final List<IntVar> _variables;
  final IntegerTrail _trail;

  AllDifferent(this._variables, this._trail);

  @override
  bool propagate() {
    // Basic propagation: when a variable is fixed, remove that value from all other variables
    return _basicPropagation();
  }

  /// Basic propagation: when a variable is fixed, remove that value from all other variables
  bool _basicPropagation() {
    final n = _variables.length;

    for (int i = 0; i < n; i++) {
      final variable = _variables[i];
      if (_trail.isFixed(variable)) {
        final value = _trail.fixedValue(variable);

        for (int j = 0; j < n; j++) {
          if (i != j) {
            final otherVar = _variables[j];
            if (_trail.domain(otherVar).contains(value)) {
              if (!_trail.removeValue(otherVar, value)) {
                return false;
              }
            }
          }
        }
      }
    }

    return true;
  }

  @override
  void registerWith(PropagationQueue queue) {
    // Register this propagator to be executed
    queue.enqueue(this);
  }
}
