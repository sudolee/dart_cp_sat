/// Main CP-SAT solver engine.
///
/// This file corresponds to OR-Tools' ortools/sat/cp_model_solver.h
/// It provides a high-level API for building and solving constraint programming models.

import 'integer.dart';
import 'integer_base.dart';
import 'all_different.dart';
import 'linear_constraint.dart';

/// Main solver engine implementing constraint programming with SAT solving techniques.
/// This is a port of Google OR-Tools CP-SAT solver core concepts.
class CpModelSolver {
  final IntegerTrail _trail = IntegerTrail();
  final List<Propagator> _propagators = [];

  /// Gets the integer trail for direct access if needed.
  IntegerTrail get trail => _trail;

  /// Creates a new integer variable with the given domain.
  IntVar addVariable(Domain domain) {
    return _trail.addVariable(domain);
  }

  /// Creates a new integer variable with a range domain [min, max].
  IntVar addVariableWithRange(int min, int max) {
    return _trail.addVariableWithRange(min, max);
  }

  /// Adds an AllDifferent constraint to the model.
  void addAllDifferent(List<IntVar> variables) {
    final propagator = AllDifferent(variables, _trail);
    _propagators.add(propagator);
    // Watch all variables for changes
    for (final variable in variables) {
      _trail.watch(variable, propagator);
    }
    // Initial propagation
    propagator.registerWith(_trail.queue);
  }

  /// Adds a linear constraint: lowerBound <= sum(coeffs[i] * vars[i]) <= upperBound
  void addLinearConstraint(
    List<IntVar> variables,
    List<int> coefficients,
    int lowerBound,
    int upperBound,
  ) {
    final propagator = LinearConstraint(
      variables,
      coefficients,
      lowerBound,
      upperBound,
      _trail,
    );
    _propagators.add(propagator);
    // Watch all variables for changes
    for (final variable in variables) {
      _trail.watch(variable, propagator);
    }
    // Initial propagation
    propagator.registerWith(_trail.queue);
  }

  /// Adds an equality constraint: sum(coeffs[i] * vars[i]) == target
  void addSumConstraint(
    List<IntVar> variables,
    List<int> coefficients,
    int target,
  ) {
    addLinearConstraint(variables, coefficients, target, target);
  }

  /// Propagates all constraints until a fixed point is reached.
  bool propagate() {
    return _trail.queue.propagateUntilFixedPoint();
  }

  /// Solves the constraint satisfaction problem.
  /// Returns true if a solution is found, false otherwise.
  bool solve({int? maxSolutions, Duration? timeLimit}) {
    final startTime = DateTime.now();

    // Initial propagation
    if (!propagate()) {
      return false;
    }

    return _solveRecursive(
      maxSolutions: maxSolutions,
      startTime: startTime,
      timeLimit: timeLimit,
    );
  }

  bool _solveRecursive({
    int? maxSolutions,
    required DateTime startTime,
    Duration? timeLimit,
    int solutionsFound = 0,
  }) {
    // Check time limit
    if (timeLimit != null) {
      if (DateTime.now().difference(startTime) > timeLimit) {
        return false;
      }
    }

    // Check solution limit
    if (maxSolutions != null && solutionsFound >= maxSolutions) {
      return true;
    }

    // Find an unassigned variable
    final unassignedVar = _findUnassignedVariable();
    if (unassignedVar == null) {
      // All variables are assigned, we have a solution
      // Save the solution state
      _saveSolution();
      return true;
    }

    // Try values in the variable's domain (ordered by heuristic)
    final domain = _trail.domain(unassignedVar);
    final values = _orderValues(unassignedVar, domain.values);
    
    for (final value in values) {
      if (_assignAndSolve(unassignedVar, value, maxSolutions, startTime, timeLimit)) {
        return true;
      }
    }

    return false;
  }

  /// Orders values for a variable using a heuristic.
  /// Currently uses simple ordering, but could be improved with value ordering heuristics.
  List<int> _orderValues(IntVar variable, List<int> values) {
    // For now, just return values as-is
    // Could be improved with: least constraining value, etc.
    return List.from(values);
  }

  bool _assignAndSolve(
    IntVar variable,
    int value,
    int? maxSolutions,
    DateTime startTime,
    Duration? timeLimit,
  ) {
    // Save current state
    final savedDomains = <int, List<int>>{};
    for (int i = 0; i < _trail.numVariables; i++) {
      savedDomains[i] = List.from(_trail.domain(IntVar(i)).values);
    }

    // Assign the value and propagate
    final success = _trail.setDomain(variable, Domain.fromValues([value]));
    if (!success) {
      return false;
    }

    // Propagate constraints
    if (!propagate()) {
      // Restore state on failure
      _restoreState(savedDomains);
      return false;
    }

    // Recursively solve
    final result = _solveRecursive(
      maxSolutions: maxSolutions,
      startTime: startTime,
      timeLimit: timeLimit,
    );

    // Only restore state if we didn't find a solution
    // If we found a solution, keep the state to preserve the solution
    if (!result) {
      _restoreState(savedDomains);
    }

    return result;
  }

  void _restoreState(Map<int, List<int>> savedDomains) {
    for (final entry in savedDomains.entries) {
      _trail.domains[entry.key] = Domain.fromValues(entry.value);
    }
    // Clear the propagation queue since we're backtracking
    _trail.queue.clear();
  }

  IntVar? _findUnassignedVariable() {
    // Use minimum domain size heuristic (MRV - Minimum Remaining Values)
    IntVar? bestVar;
    int bestSize = 1000000;

    for (int i = 0; i < _trail.numVariables; i++) {
      final variable = IntVar(i);
      final domain = _trail.domain(variable);

      if (domain.size > 1 && domain.size < bestSize) {
        bestSize = domain.size;
        bestVar = variable;

        // Can't do better than 2
        if (bestSize == 2) break;
      }
    }

    return bestVar;
  }

  /// Gets the current solution as a map from variables to values.
  Map<IntVar, int> getSolution() {
    final solution = <IntVar, int>{};
    for (int i = 0; i < _trail.numVariables; i++) {
      final variable = IntVar(i);
      if (_trail.isFixed(variable)) {
        solution[variable] = _trail.fixedValue(variable);
      } else {
        // If not fixed, use the minimum value
        solution[variable] = _trail.lowerBound(variable);
      }
    }
    return solution;
  }

  /// Checks if a variable is fixed (has only one possible value).
  bool isVariableFixed(IntVar variable) {
    return _trail.isFixed(variable);
  }

  // Store the solution when found
  List<int>? _solutionValues;

  void _saveSolution() {
    _solutionValues = List.generate(_trail.numVariables, (i) {
      final v = IntVar(i);
      return _trail.isFixed(v) ? _trail.fixedValue(v) : _trail.lowerBound(v);
    });
  }

  /// Gets the value of a variable in the saved solution.
  int getVariableValue(IntVar variable) {
    if (_solutionValues != null && variable.id < _solutionValues!.length) {
      return _solutionValues![variable.id];
    }
    // Fallback to current trail state
    if (_trail.isFixed(variable)) {
      return _trail.fixedValue(variable);
    }
    return _trail.lowerBound(variable);
  }
}
