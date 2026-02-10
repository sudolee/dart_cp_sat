/// CP-SAT Solver - A Dart port of Google OR-Tools CP-SAT
///
/// This library provides constraint programming and SAT solving capabilities
/// for solving combinatorial optimization problems.
///
/// ## Example
/// ```dart
/// import 'package:cp_sat/cp_sat.dart';
///
/// void main() {
///   final solver = CpModelSolver();
///
///   // Create variables
///   final x = solver.addVariableWithRange(0, 10);
///   final y = solver.addVariableWithRange(0, 10);
///
///   // Add constraints
///   solver.addAllDifferent([x, y]);
///   solver.addSumConstraint([x, y], [1, 1], 10);
///
///   // Solve
///   if (solver.solve()) {
///     print('x = ${solver.getVariableValue(x)}');
///     print('y = ${solver.getVariableValue(y)}');
///   }
/// }
/// ```

library cp_sat;

// Core types
export 'src/integer.dart' show IntVar, Domain, IntegerLiteral;

// Base classes
export 'src/integer_base.dart' show Propagator, PropagationQueue, IntegerTrail;

// Constraints
export 'src/all_different.dart' show AllDifferent;
export 'src/linear_constraint.dart' show SumConstraint, LinearConstraint;

// Solver
export 'src/cp_model_solver.dart' show CpModelSolver;
