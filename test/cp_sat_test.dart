/// Tests for cp_sat library - General Constraint Programming
///
/// These tests verify the core constraint programming functionality.

import 'package:test/test.dart';
import 'package:cp_sat/cp_sat.dart';

void main() {
  group('CpModelSolver Tests', () {
    test('Create variables', () {
      final solver = CpModelSolver();
      
      final x = solver.addVariableWithRange(0, 10);
      final y = solver.addVariable(Domain.fromValues([1, 3, 5, 7, 9]));
      
      expect(solver.trail.numVariables, equals(2));
      expect(solver.trail.lowerBound(x), equals(0));
      expect(solver.trail.upperBound(x), equals(10));
      expect(solver.trail.domain(y).values, equals([1, 3, 5, 7, 9]));
    });

    test('AllDifferent constraint', () {
      final solver = CpModelSolver();
      
      final x = solver.addVariableWithRange(1, 3);
      final y = solver.addVariableWithRange(1, 3);
      final z = solver.addVariableWithRange(1, 3);
      
      solver.addAllDifferent([x, y, z]);
      
      // Initial propagation should not fail
      expect(solver.propagate(), isTrue);
      
      // Solve should find a solution
      expect(solver.solve(), isTrue);
      
      // All values should be different
      final vx = solver.getVariableValue(x);
      final vy = solver.getVariableValue(y);
      final vz = solver.getVariableValue(z);
      
      expect(vx, isNot(equals(vy)));
      expect(vx, isNot(equals(vz)));
      expect(vy, isNot(equals(vz)));
    });

    test('Sum constraint', () {
      final solver = CpModelSolver();
      
      final x = solver.addVariableWithRange(1, 5);
      final y = solver.addVariableWithRange(1, 5);
      
      // x + y = 7
      solver.addSumConstraint([x, y], [1, 1], 7);
      
      expect(solver.solve(), isTrue);
      
      final vx = solver.getVariableValue(x);
      final vy = solver.getVariableValue(y);
      
      expect(vx + vy, equals(7));
    });

    test('Linear constraint', () {
      final solver = CpModelSolver();
      
      final x = solver.addVariableWithRange(0, 10);
      final y = solver.addVariableWithRange(0, 10);
      
      // 2x + 3y <= 20
      solver.addLinearConstraint([x, y], [2, 3], 0, 20);
      
      expect(solver.solve(), isTrue);
      
      final vx = solver.getVariableValue(x);
      final vy = solver.getVariableValue(y);
      
      expect(2 * vx + 3 * vy, lessThanOrEqualTo(20));
    });

    test('Impossible constraint', () {
      final solver = CpModelSolver();
      
      final x = solver.addVariableWithRange(1, 3);
      final y = solver.addVariableWithRange(1, 3);
      
      // x + y = 10 (impossible with ranges 1-3)
      solver.addSumConstraint([x, y], [1, 1], 10);
      
      expect(solver.solve(), isFalse);
    });

    test('Multiple constraints', () {
      final solver = CpModelSolver();
      
      final x = solver.addVariableWithRange(1, 5);
      final y = solver.addVariableWithRange(1, 5);
      final z = solver.addVariableWithRange(1, 5);
      
      // All different
      solver.addAllDifferent([x, y, z]);
      
      // x + y = z
      solver.addSumConstraint([x, y, z], [1, 1, -1], 0);
      
      expect(solver.solve(), isTrue);
      
      final vx = solver.getVariableValue(x);
      final vy = solver.getVariableValue(y);
      final vz = solver.getVariableValue(z);
      
      expect(vx + vy, equals(vz));
      expect(vx, isNot(equals(vy)));
      expect(vx, isNot(equals(vz)));
      expect(vy, isNot(equals(vz)));
    });
  });

  group('AllDifferent Tests', () {
    test('Basic AllDifferent', () {
      final solver = CpModelSolver();
      
      final vars = <IntVar>[];
      for (int i = 0; i < 5; i++) {
        vars.add(solver.addVariableWithRange(1, 5));
      }
      
      solver.addAllDifferent(vars);
      
      expect(solver.solve(), isTrue);
      
      final values = vars.map((v) => solver.getVariableValue(v)).toList();
      expect(values.toSet().length, equals(5));
    });

    test('AllDifferent with fixed values', () {
      final solver = CpModelSolver();
      
      final x = solver.addVariableWithRange(1, 3);
      final y = solver.addVariableWithRange(1, 3);
      final z = solver.addVariableWithRange(1, 3);
      
      solver.addAllDifferent([x, y, z]);
      
      // Fix x = 1
      solver.trail.setDomain(x, Domain.fromValues([1]));
      
      expect(solver.propagate(), isTrue);
      
      // y and z should not be able to take value 1
      expect(solver.trail.domain(y).contains(1), isFalse);
      expect(solver.trail.domain(z).contains(1), isFalse);
    });
  });

  group('Linear Constraint Tests', () {
    test('Equality constraint', () {
      final solver = CpModelSolver();
      
      final x = solver.addVariableWithRange(1, 10);
      final y = solver.addVariableWithRange(1, 10);
      
      // 2x = y
      solver.addSumConstraint([x, y], [2, -1], 0);
      
      expect(solver.solve(), isTrue);
      
      expect(2 * solver.getVariableValue(x), equals(solver.getVariableValue(y)));
    });

    test('Inequality constraint', () {
      final solver = CpModelSolver();
      
      final x = solver.addVariableWithRange(0, 10);
      final y = solver.addVariableWithRange(0, 10);
      
      // x + y <= 5
      solver.addLinearConstraint([x, y], [1, 1], 0, 5);
      
      expect(solver.solve(), isTrue);
      
      expect(solver.getVariableValue(x) + solver.getVariableValue(y), lessThanOrEqualTo(5));
    });
  });

  group('Domain Operations Tests', () {
    test('Domain intersection', () {
      final d1 = Domain.fromRange(1, 10);
      final d2 = Domain.fromRange(5, 15);
      
      final intersection = d1.intersect(d2);
      
      expect(intersection.min, equals(5));
      expect(intersection.max, equals(10));
    });

    test('Domain remove value', () {
      final d = Domain.fromRange(1, 5);
      
      final removed = d.remove(3);
      
      expect(removed.contains(3), isFalse);
      expect(removed.values, equals([1, 2, 4, 5]));
    });

    test('Domain with bounds', () {
      final d = Domain.fromRange(1, 10);
      
      final lowerBounded = d.withLowerBound(5);
      expect(lowerBounded.min, equals(5));
      expect(lowerBounded.max, equals(10));
      
      final upperBounded = d.withUpperBound(7);
      expect(upperBounded.min, equals(1));
      expect(upperBounded.max, equals(7));
    });
  });
}
