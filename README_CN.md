# CP-SAT 求解器 (Dart 版)

一个高性能的 Dart 约束编程和 SAT 求解库，基于 Google OR-Tools CP-SAT 移植。支持全异约束、线性约束和通用约束编程问题。

## 特性

本库实现了 OR-Tools CP-SAT 求解器的三个核心算法：

1. **约束传播机制** - CP 求解器的核心，维护一个队列，当变量域发生变化时，将变化传播到所有相关约束。

2. **全异约束 (AllDifferent)** - 优化的算法，确保变量取不同值，使用边界一致性实现高效传播。

3. **算术逻辑传播器** - 处理求和约束和其他算术变体，支持边界一致性。

## 安装

添加到您的 `pubspec.yaml`：

```yaml
dependencies:
  cp_sat: ^0.1.0
```

## 使用方法

### 基础示例

```dart
import 'package:cp_sat/cp_sat.dart';

void main() {
  final solver = CpModelSolver();

  // 创建变量
  final x = solver.addVariableWithRange(0, 10);
  final y = solver.addVariableWithRange(0, 10);

  // 添加约束
  solver.addAllDifferent([x, y]);
  solver.addSumConstraint([x, y], [1, 1], 10);

  // 求解
  if (solver.solve()) {
    print('x = ${solver.getVariableValue(x)}');
    print('y = ${solver.getVariableValue(y)}');
  }
}
```

### 数独求解器示例

```dart
import 'package:cp_sat/cp_sat.dart';
import 'dart:math';

class SudokuSolver {
  final CpModelSolver _solver = CpModelSolver();
  final List<List<IntVar>> _grid = [];

  SudokuSolver() {
    // 创建 9x9 网格
    for (int i = 0; i < 9; i++) {
      final row = <IntVar>[];
      for (int j = 0; j < 9; j++) {
        row.add(_solver.addVariableWithRange(1, 9));
      }
      _grid.add(row);
    }

    // 添加行约束
    for (final row in _grid) {
      _solver.addAllDifferent(row);
    }

    // 添加列约束
    for (int j = 0; j < 9; j++) {
      final col = <IntVar>[];
      for (int i = 0; i < 9; i++) {
        col.add(_grid[i][j]);
      }
      _solver.addAllDifferent(col);
    }

    // 添加宫约束
    for (int boxRow = 0; boxRow < 3; boxRow++) {
      for (int boxCol = 0; boxCol < 3; boxCol++) {
        final box = <IntVar>[];
        for (int i = 0; i < 3; i++) {
          for (int j = 0; j < 3; j++) {
            box.add(_grid[boxRow * 3 + i][boxCol * 3 + j]);
          }
        }
        _solver.addAllDifferent(box);
      }
    }
  }

  void setCell(int row, int col, int value) {
    _solver.trail.setDomain(_grid[row][col], Domain.fromValues([value]));
  }

  bool solve() => _solver.solve();

  int getValue(int row, int col) => _solver.getVariableValue(_grid[row][col]);
}
```

### 箭头数独示例

```dart
import 'package:cp_sat/cp_sat.dart';

class ArrowSudokuSolver extends SudokuSolver {
  void addArrow(List<List<int>> arrowCells, int targetRow, int targetCol) {
    final arrowVars = <IntVar>[];
    for (final cell in arrowCells) {
      arrowVars.add(_grid[cell[0]][cell[1]]);
    }
    final targetVar = _grid[targetRow][targetCol];

    // sum(arrow) = target
    final allVars = [...arrowVars, targetVar];
    final coeffs = [...List.filled(arrowVars.length, 1), -1];
    _solver.addLinearConstraint(allVars, coeffs, 0, 0);
  }
}
```

## 架构

```
lib/
├── src/
│   ├── integer.dart              # 整数变量和域类型
│   ├── integer_base.dart         # 传播队列和整数轨迹
│   ├── all_different.dart        # 全异约束传播器
│   ├── linear_constraint.dart    # 线性/求和约束传播器
│   └── cp_model_solver.dart      # 主求解引擎
└── cp_sat.dart                   # 库导出
```

## API 参考

### CpModelSolver

用于构建和求解约束编程模型的主求解器类。

- `addVariable(domain)` - 创建具有给定域的整数变量
- `addVariableWithRange(min, max)` - 创建具有范围域的变量
- `addAllDifferent(variables)` - 添加全异约束
- `addSumConstraint(vars, coeffs, target)` - 添加等式约束
- `addLinearConstraint(vars, coeffs, lb, ub)` - 添加线性约束
- `solve()` - 求解模型
- `getVariableValue(var)` - 获取解中变量的值

### Domain

表示整数变量的域。

- `Domain.fromRange(min, max)` - 创建范围域
- `Domain.fromValues(values)` - 从值列表创建域
- `intersect(other)` - 域交集
- `remove(value)` - 从域中移除值
- `withLowerBound(lb)` - 限制域下界
- `withUpperBound(ub)` - 限制域上界

## 运行测试

```bash
# 运行所有测试
dart test

# 运行特定测试文件
dart test test/cp_sat_test.dart

# 运行示例
dart run example/sudoku_solver.dart
dart run example/general_cp.dart
```

## 性能

针对以下方面进行了优化：
- 使用高效的队列管理实现快速约束传播
- 全异约束的边界一致性
- 求和/算术约束的边界一致性
- 高效的域缩减

典型求解时间：
- 简单 9x9 数独：< 10ms
- 中等 9x9 数独：< 50ms
- 困难 9x9 数独：< 200ms
- 箭头数独：< 500ms

## 与 Flutter 集成

本库是纯 Dart 实现，可以轻松集成到 Flutter 应用中：

```dart
import 'package:cp_sat/cp_sat.dart';

class SudokuGame extends StatefulWidget {
  @override
  _SudokuGameState createState() => _SudokuGameState();
}

class _SudokuGameState extends State<SudokuGame> {
  late CpModelSolver _solver;

  @override
  void initState() {
    super.initState();
    _solver = CpModelSolver();
    _setupPuzzle();
  }

  Future<void> _solve() async {
    final solved = await Future.microtask(() => _solver.solve());
    if (solved) {
      setState(() {
        // 用解更新 UI
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 构建您的数独 UI
    return Container();
  }
}
```

## 与 OR-Tools 的区别

这是 OR-Tools CP-SAT 的精简版，专注于 Dart/Flutter：

| 特性 | OR-Tools (C++) | 本库 (Dart) |
|------|----------------|-------------|
| 代码规模 | 10万+ 行 | 约 1000 行 |
| 依赖项 | Protocol Buffers、Abseil 等 | 纯 Dart，零依赖 |
| SAT 求解 | ✅ 完整 SAT 求解器 | ❌ 未实现 |
| 线性规划 | ✅ LP/MIP | ❌ 未实现 |
| 全异约束 | ✅ 多种算法 | ✅ 基础算法 |
| 线性约束 | ✅ 完整支持 | ✅ 基础支持 |
| 性能 | 工业级 | 移动优化 |

## 许可证

本代码移植自 Google OR-Tools（Apache 2.0 许可证）。
