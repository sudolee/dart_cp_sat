/// Example: General Constraint Programming using cp_sat library
///
/// This demonstrates various constraint programming problems that can be solved
/// using the cp_sat library.

import 'package:cp_sat/cp_sat.dart';

void main() {
  print('=== General Constraint Programming Examples ===\n');

  // Example 1: Send More Money puzzle
  sendMoreMoneyExample();

  // Example 2: N-Queens problem
  nQueensExample(8);

  // Example 3: Magic Square
  magicSquareExample(3);

  // Example 4: Simple scheduling
  schedulingExample();
}

/// Example 1: Send More Money
/// Find distinct digits for S, E, N, D, M, O, R, Y such that:
///   S E N D
/// + M O R E
/// ---------
/// M O N E Y
void sendMoreMoneyExample() {
  print('--- Send More Money ---');

  final solver = CpModelSolver();

  // Create variables for each letter
  final s = solver.addVariableWithRange(1, 9);  // S cannot be 0
  final e = solver.addVariableWithRange(0, 9);
  final n = solver.addVariableWithRange(0, 9);
  final d = solver.addVariableWithRange(0, 9);
  final m = solver.addVariableWithRange(1, 9);  // M cannot be 0
  final o = solver.addVariableWithRange(0, 9);
  final r = solver.addVariableWithRange(0, 9);
  final y = solver.addVariableWithRange(0, 9);

  final letters = [s, e, n, d, m, o, r, y];

  // All letters must have different values
  solver.addAllDifferent(letters);

  // The equation: SEND + MORE = MONEY
  // 1000*S + 100*E + 10*N + D + 1000*M + 100*O + 10*R + E
  // = 10000*M + 1000*O + 100*N + 10*E + Y
  // Rearranged: 1000*S + 101*E + 10*N + D - 9000*M - 900*O + 10*R - Y = 0
  solver.addSumConstraint(
    [s, e, n, d, m, o, r, y],
    [1000, 101, 10, 1, -9000, -900, 10, -1],
    0,
  );

  if (solver.solve()) {
    print('Solution found:');
    print('S=${solver.getVariableValue(s)} E=${solver.getVariableValue(e)} '
          'N=${solver.getVariableValue(n)} D=${solver.getVariableValue(d)}');
    print('M=${solver.getVariableValue(m)} O=${solver.getVariableValue(o)} '
          'R=${solver.getVariableValue(r)}');
    print('Y=${solver.getVariableValue(y)}');

    final send = 1000 * solver.getVariableValue(s) +
                 100 * solver.getVariableValue(e) +
                 10 * solver.getVariableValue(n) +
                 solver.getVariableValue(d);
    final more = 1000 * solver.getVariableValue(m) +
                 100 * solver.getVariableValue(o) +
                 10 * solver.getVariableValue(r) +
                 solver.getVariableValue(e);
    final money = 10000 * solver.getVariableValue(m) +
                  1000 * solver.getVariableValue(o) +
                  100 * solver.getVariableValue(n) +
                  10 * solver.getVariableValue(e) +
                  solver.getVariableValue(y);
    print('$send + $more = $money');
  } else {
    print('No solution found');
  }
  print('');
}

/// Example 2: N-Queens Problem
/// Place N queens on an N×N chessboard such that no two queens attack each other
void nQueensExample(int n) {
  print('--- $n-Queens Problem ---');

  final solver = CpModelSolver();

  // queens[i] represents the row of the queen in column i
  final queens = <IntVar>[];
  for (int i = 0; i < n; i++) {
    queens.add(solver.addVariableWithRange(0, n - 1));
  }

  // All queens must be in different rows
  solver.addAllDifferent(queens);

  // No two queens can be on the same diagonal
  // For diagonal: row - col is constant
  final diag1 = <IntVar>[];
  for (int i = 0; i < n; i++) {
    // Create auxiliary variable for row - col
    final d = solver.addVariableWithRange(-n + 1, n - 1);
    // d = queens[i] - i
    solver.addSumConstraint([queens[i], d], [1, -1], i);
    diag1.add(d);
  }
  solver.addAllDifferent(diag1);

  // For anti-diagonal: row + col is constant
  final diag2 = <IntVar>[];
  for (int i = 0; i < n; i++) {
    // Create auxiliary variable for row + col
    final d = solver.addVariableWithRange(0, 2 * n - 2);
    // d = queens[i] + i
    solver.addSumConstraint([queens[i], d], [1, -1], -i);
    diag2.add(d);
  }
  solver.addAllDifferent(diag2);

  if (solver.solve()) {
    print('Solution found:');
    for (int row = 0; row < n; row++) {
      final line = StringBuffer();
      for (int col = 0; col < n; col++) {
        if (solver.getVariableValue(queens[col]) == row) {
          line.write('Q ');
        } else {
          line.write('. ');
        }
      }
      print(line.toString());
    }
  } else {
    print('No solution found');
  }
  print('');
}

/// Example 3: Magic Square
/// Fill an n×n grid with numbers 1 to n² such that all rows, columns, and diagonals
/// sum to the same value (magic constant)
void magicSquareExample(int n) {
  print('--- Magic Square ($n×$n) ---');

  final solver = CpModelSolver();

  // Create grid
  final grid = <List<IntVar>>[];
  final allVars = <IntVar>[];

  for (int i = 0; i < n; i++) {
    final row = <IntVar>[];
    for (int j = 0; j < n; j++) {
      final v = solver.addVariableWithRange(1, n * n);
      row.add(v);
      allVars.add(v);
    }
    grid.add(row);
  }

  // All numbers must be different
  solver.addAllDifferent(allVars);

  // Magic constant
  final magicSum = n * (n * n + 1) ~/ 2;
  print('Magic sum: $magicSum');

  // Row constraints
  for (int i = 0; i < n; i++) {
    solver.addSumConstraint(grid[i], List.filled(n, 1), magicSum);
  }

  // Column constraints
  for (int j = 0; j < n; j++) {
    final col = <IntVar>[];
    for (int i = 0; i < n; i++) {
      col.add(grid[i][j]);
    }
    solver.addSumConstraint(col, List.filled(n, 1), magicSum);
  }

  // Diagonal constraints
  final diag1 = <IntVar>[];
  final diag2 = <IntVar>[];
  for (int i = 0; i < n; i++) {
    diag1.add(grid[i][i]);
    diag2.add(grid[i][n - 1 - i]);
  }
  solver.addSumConstraint(diag1, List.filled(n, 1), magicSum);
  solver.addSumConstraint(diag2, List.filled(n, 1), magicSum);

  if (solver.solve()) {
    print('Solution found:');
    for (int i = 0; i < n; i++) {
      final row = <int>[];
      for (int j = 0; j < n; j++) {
        row.add(solver.getVariableValue(grid[i][j]));
      }
      print(row.map((v) => v.toString().padLeft(2)).join(' '));
    }
  } else {
    print('No solution found');
  }
  print('');
}

/// Example 4: Simple Job Scheduling
/// Schedule jobs on machines with constraints
void schedulingExample() {
  print('--- Simple Job Scheduling ---');

  final solver = CpModelSolver();

  // 3 jobs, each with start time and duration
  // Job 1: duration 3, must finish before job 2 starts
  // Job 2: duration 2, must finish before job 3 starts
  // Job 3: duration 4

  final start1 = solver.addVariableWithRange(0, 10);
  final start2 = solver.addVariableWithRange(0, 10);
  final start3 = solver.addVariableWithRange(0, 10);

  final duration1 = 3;
  final duration2 = 2;
  final duration3 = 4;

  // Job 1 finishes before job 2 starts: start1 + 3 <= start2
  // => start1 - start2 <= -3
  solver.addSumConstraint([start1, start2], [1, -1], -duration1);

  // Job 2 finishes before job 3 starts: start2 + 2 <= start3
  // => start2 - start3 <= -2
  solver.addSumConstraint([start2, start3], [1, -1], -duration2);

  // Minimize makespan (when all jobs finish)
  // For simplicity, we just find a feasible solution here

  if (solver.solve()) {
    print('Schedule found:');
    print('Job 1: starts at ${solver.getVariableValue(start1)}, duration $duration1');
    print('Job 2: starts at ${solver.getVariableValue(start2)}, duration $duration2');
    print('Job 3: starts at ${solver.getVariableValue(start3)}, duration $duration3');

    final makespan = solver.getVariableValue(start3) + duration3;
    print('Makespan: $makespan');
  } else {
    print('No solution found');
  }
  print('');
}
