/// Example: Sudoku solver using cp_sat library
///
/// This demonstrates how to use the cp_sat library to solve Sudoku puzzles.

import 'dart:math';
import 'package:cp_sat/cp_sat.dart';

/// Solver for standard Sudoku puzzles.
class SudokuSolver {
  final CpModelSolver _solver;
  final List<List<IntVar>> _grid;
  final int _size;
  final int _boxSize;

  SudokuSolver(this._size)
      : _boxSize = sqrt(_size).toInt(),
        _solver = CpModelSolver(),
        _grid = [] {
    _initializeGrid();
  }

  void _initializeGrid() {
    for (int row = 0; row < _size; row++) {
      final rowCells = <IntVar>[];
      for (int col = 0; col < _size; col++) {
        final cellVar = _solver.addVariableWithRange(1, _size);
        rowCells.add(cellVar);
      }
      _grid.add(rowCells);
    }
    _addStandardConstraints();
  }

  void _addStandardConstraints() {
    // Row constraints
    for (int row = 0; row < _size; row++) {
      _solver.addAllDifferent(_grid[row]);
    }

    // Column constraints
    for (int col = 0; col < _size; col++) {
      final colVars = <IntVar>[];
      for (int row = 0; row < _size; row++) {
        colVars.add(_grid[row][col]);
      }
      _solver.addAllDifferent(colVars);
    }

    // Box constraints
    for (int boxRow = 0; boxRow < _boxSize; boxRow++) {
      for (int boxCol = 0; boxCol < _boxSize; boxCol++) {
        final boxVars = <IntVar>[];
        for (int r = 0; r < _boxSize; r++) {
          for (int c = 0; c < _boxSize; c++) {
            final row = boxRow * _boxSize + r;
            final col = boxCol * _boxSize + c;
            boxVars.add(_grid[row][col]);
          }
        }
        _solver.addAllDifferent(boxVars);
      }
    }
  }

  /// Sets a cell to a specific value.
  bool setCellValue(int row, int col, int value) {
    final cell = _grid[row][col];
    return _solver.trail.setDomain(cell, Domain.fromValues([value]));
  }

  /// Sets initial values from a puzzle grid.
  void setInitialValues(List<List<int?>> puzzle) {
    for (int row = 0; row < _size; row++) {
      for (int col = 0; col < _size; col++) {
        final value = puzzle[row][col];
        if (value != null) {
          setCellValue(row, col, value);
        }
      }
    }
  }

  /// Solves the Sudoku puzzle.
  bool solve({Duration? timeLimit}) {
    return _solver.solve(timeLimit: timeLimit);
  }

  /// Gets the solution as a 2D list.
  List<List<int>> getSolution() {
    final solution = <List<int>>[];
    for (int row = 0; row < _size; row++) {
      final rowValues = <int>[];
      for (int col = 0; col < _size; col++) {
        final cell = _grid[row][col];
        rowValues.add(_solver.getVariableValue(cell));
      }
      solution.add(rowValues);
    }
    return solution;
  }
}

void main() {
  print('=== Sudoku Solver Example ===\n');

  final solver = SudokuSolver(9);

  // Example puzzle (0 represents empty cells)
  final puzzle = [
    [5, 3, 0, 0, 7, 0, 0, 0, 0],
    [6, 0, 0, 1, 9, 5, 0, 0, 0],
    [0, 9, 8, 0, 0, 0, 0, 6, 0],
    [8, 0, 0, 0, 6, 0, 0, 0, 3],
    [4, 0, 0, 8, 0, 3, 0, 0, 1],
    [7, 0, 0, 0, 2, 0, 0, 0, 6],
    [0, 6, 0, 0, 0, 0, 2, 8, 0],
    [0, 0, 0, 4, 1, 9, 0, 0, 5],
    [0, 0, 0, 0, 8, 0, 0, 7, 9],
  ];

  // Convert to nullable format
  final nullablePuzzle = puzzle.map((row) => 
    row.map((v) => v == 0 ? null : v).toList()
  ).toList();

  print('Puzzle:');
  _printGrid(puzzle);

  solver.setInitialValues(nullablePuzzle);

  final stopwatch = Stopwatch()..start();
  final solved = solver.solve();
  stopwatch.stop();

  print('\nSolved: $solved');
  print('Time: ${stopwatch.elapsedMilliseconds}ms');

  if (solved) {
    final solution = solver.getSolution();
    print('\nSolution:');
    _printGrid(solution);
  }
}

void _printGrid(List<List<int>> grid) {
  for (int row = 0; row < grid.length; row++) {
    if (row % 3 == 0 && row > 0) {
      print('------+-------+------');
    }
    final line = StringBuffer();
    for (int col = 0; col < grid[row].length; col++) {
      if (col % 3 == 0 && col > 0) {
        line.write(' | ');
      }
      final value = grid[row][col];
      line.write(value != 0 ? '$value ' : '. ');
    }
    print(line.toString());
  }
}
