/// Linear constraint propagators for sum and linear constraints.
///
/// This file corresponds to OR-Tools' ortools/sat/linear_constraint.h

import 'dart:math';
import 'integer.dart';
import 'integer_base.dart';

/// Propagator for sum constraints with bounds consistency.
/// Implements: sum(coeffs[i] * vars[i]) <= target
class SumConstraint implements Propagator {
  final List<IntVar> _variables;
  final List<int> _coefficients;
  final int _target;
  final IntegerTrail _trail;

  SumConstraint(
    this._variables,
    this._coefficients,
    this._target,
    this._trail,
  );

  @override
  bool propagate() {
    if (!_propagate()) return false;
    return true;
  }

  /// Propagates the upper bound constraint: sum(coeffs[i] * vars[i]) <= target
  bool _propagate() {
    final n = _variables.length;

    // Compute sum of all terms at their maximum values
    int sumMax = 0;
    for (int i = 0; i < n; i++) {
      final coeff = _coefficients[i];
      final variable = _variables[i];
      if (coeff > 0) {
        sumMax += coeff * _trail.upperBound(variable);
      } else {
        sumMax += coeff * _trail.lowerBound(variable);
      }
    }

    // If even the maximum sum is <= target, constraint is always satisfied
    if (sumMax <= _target) {
      return true;
    }

    // Otherwise, we need to tighten bounds
    for (int i = 0; i < n; i++) {
      final coeff = _coefficients[i];
      final variable = _variables[i];

      if (coeff == 0) continue;

      // Compute sum of all other terms at their minimum values
      int sumOtherMin = 0;
      for (int j = 0; j < n; j++) {
        if (i != j) {
          final c = _coefficients[j];
          final v = _variables[j];
          if (c > 0) {
            sumOtherMin += c * _trail.lowerBound(v);
          } else {
            sumOtherMin += c * _trail.upperBound(v);
          }
        }
      }

      // coeff * variable + sumOtherMin <= target
      // coeff * variable <= target - sumOtherMin
      if (coeff > 0) {
        // variable <= (target - sumOtherMin) / coeff
        final maxVar = ((_target - sumOtherMin) / coeff).floor();
        if (maxVar < _trail.upperBound(variable)) {
          if (!_trail.setUpperBound(variable, maxVar)) {
            return false;
          }
        }
      } else {
        // coeff < 0, so dividing flips the inequality
        // variable >= (target - sumOtherMin) / coeff
        final minVar = ((_target - sumOtherMin) / coeff).ceil();
        if (minVar > _trail.lowerBound(variable)) {
          if (!_trail.setLowerBound(variable, minVar)) {
            return false;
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

/// Propagator for linear constraints: lowerBound <= sum(coeffs[i] * vars[i]) <= upperBound
class LinearConstraint implements Propagator {
  final List<IntVar> _variables;
  final List<int> _coefficients;
  final int _lowerBound;
  final int _upperBound;
  final IntegerTrail _trail;

  LinearConstraint(
    this._variables,
    this._coefficients,
    this._lowerBound,
    this._upperBound,
    this._trail,
  );

  @override
  bool propagate() {
    // Upper bound: sum <= upperBound
    final upperPropagator = SumConstraint(
      _variables,
      _coefficients,
      _upperBound,
      _trail,
    );
    if (!upperPropagator.propagate()) return false;

    // Lower bound: sum >= lowerBound
    // Convert to: -sum <= -lowerBound
    final negatedCoeffs = _coefficients.map((c) => -c).toList();
    final lowerPropagator = SumConstraint(
      _variables,
      negatedCoeffs,
      -_lowerBound,
      _trail,
    );
    if (!lowerPropagator.propagate()) return false;

    return true;
  }

  @override
  void registerWith(PropagationQueue queue) {
    // Register this propagator to be executed
    queue.enqueue(this);
  }
}
