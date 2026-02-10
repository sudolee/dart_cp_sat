/// Integer variable and domain representations for constraint programming.
///
/// This file corresponds to OR-Tools' ortools/sat/integer.h

import 'dart:math';

/// Represents an integer variable in the constraint programming model.
class IntVar {
  final int id;
  const IntVar(this.id);

  @override
  bool operator ==(Object other) =>
      other is IntVar && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'x$id';
}

/// Represents the domain of an integer variable as a sorted list of values.
class Domain {
  final List<int> values;
  
  Domain._(this.values);

  factory Domain.fromRange(int min, int max) {
    return Domain._(List.generate(max - min + 1, (i) => min + i));
  }

  factory Domain.fromValues(List<int> values) {
    final sorted = List<int>.from(values)..sort();
    return Domain._(sorted);
  }

  int get min => values.first;
  int get max => values.last;
  int get size => values.length;

  bool contains(int value) => values.contains(value);

  Domain intersect(Domain other) {
    final newValues = values.where(other.contains).toList();
    return Domain._(newValues);
  }

  Domain remove(int value) {
    final newValues = values.where((v) => v != value).toList();
    return Domain._(newValues);
  }

  Domain removeAll(List<int> valuesToRemove) {
    final removeSet = valuesToRemove.toSet();
    final newValues = values.where((v) => !removeSet.contains(v)).toList();
    return Domain._(newValues);
  }

  Domain withLowerBound(int lb) {
    final newValues = values.where((v) => v >= lb).toList();
    return Domain._(newValues);
  }

  Domain withUpperBound(int ub) {
    final newValues = values.where((v) => v <= ub).toList();
    return Domain._(newValues);
  }

  @override
  String toString() => '[$min..$max]';
}

/// Represents a literal in the form of x >= bound or x <= bound.
class IntegerLiteral {
  final IntVar variable;
  final int bound;
  final bool isGreaterOrEqual; // true for >=, false for <=

  IntegerLiteral.greaterOrEqual(this.variable, this.bound) : isGreaterOrEqual = true;
  IntegerLiteral.lowerOrEqual(this.variable, this.bound) : isGreaterOrEqual = false;

  @override
  String toString() => isGreaterOrEqual 
      ? 'x${variable.id} >= $bound' 
      : 'x${variable.id} <= $bound';
}
