/// Integer trail and propagation queue for constraint programming.
///
/// This file corresponds to OR-Tools' ortools/sat/integer_base.h

import 'integer.dart';

/// Abstract base class for all constraint propagators.
abstract class Propagator {
  /// Propagates the constraint, returns false if inconsistency is detected.
  bool propagate();
  
  /// Registers this propagator with the propagation queue.
  void registerWith(PropagationQueue queue);
}

/// A queue for managing propagators that need to be processed.
class PropagationQueue {
  final List<Propagator> _queue = [];
  final Set<Propagator> _inQueue = {};

  void enqueue(Propagator propagator) {
    if (!_inQueue.contains(propagator)) {
      _queue.add(propagator);
      _inQueue.add(propagator);
    }
  }

  bool propagateUntilFixedPoint() {
    while (_queue.isNotEmpty) {
      final propagator = _queue.removeAt(0);
      _inQueue.remove(propagator);

      if (!propagator.propagate()) {
        return false;
      }
    }
    return true;
  }

  void clear() {
    _queue.clear();
    _inQueue.clear();
  }

  bool get isEmpty => _queue.isEmpty;
}

/// Maintains the current state of all integer variables.
/// This is similar to IntegerTrail in OR-Tools.
class IntegerTrail {
  /// Internal storage for variable domains.
  final List<Domain> domains = [];
  
  final List<List<Propagator>> _watchers = [];
  final PropagationQueue _queue = PropagationQueue();
  
  int _numVariables = 0;

  /// Creates a new variable with the given domain.
  IntVar addVariable(Domain domain) {
    final variable = IntVar(_numVariables++);
    domains.add(Domain.fromValues(domain.values));
    _watchers.add([]);
    return variable;
  }

  /// Creates a new variable with a range domain [min, max].
  IntVar addVariableWithRange(int min, int max) {
    return addVariable(Domain.fromRange(min, max));
  }

  /// Gets the current domain of a variable.
  Domain domain(IntVar variable) => domains[variable.id];

  /// Gets the lower bound of a variable.
  int lowerBound(IntVar variable) => domains[variable.id].min;

  /// Gets the upper bound of a variable.
  int upperBound(IntVar variable) => domains[variable.id].max;

  /// Checks if a variable is fixed (has only one possible value).
  bool isFixed(IntVar variable) => domains[variable.id].size == 1;

  /// Gets the fixed value of a variable.
  /// Throws if the variable is not fixed.
  int fixedValue(IntVar variable) {
    final domain = domains[variable.id];
    if (domain.size != 1) {
      throw StateError('Variable $variable is not fixed');
    }
    return domain.min;
  }

  /// Sets the domain of a variable.
  /// Returns false if the new domain is empty (inconsistency).
  bool setDomain(IntVar variable, Domain newDomain) {
    final oldDomain = domains[variable.id];
    
    // Check if domain actually changed
    if (oldDomain.values.length == newDomain.values.length) {
      bool same = true;
      for (int i = 0; i < oldDomain.values.length; i++) {
        if (oldDomain.values[i] != newDomain.values[i]) {
          same = false;
          break;
        }
      }
      if (same) return true;
    }

    // Check for empty domain
    if (newDomain.values.isEmpty) {
      return false;
    }

    domains[variable.id] = newDomain;
    _notifyWatchers(variable);
    return true;
  }

  /// Sets the lower bound of a variable.
  bool setLowerBound(IntVar variable, int value) {
    final domain = domains[variable.id];
    if (value <= domain.min) return true;
    if (value > domain.max) return false;
    
    return setDomain(variable, domain.withLowerBound(value));
  }

  /// Sets the upper bound of a variable.
  bool setUpperBound(IntVar variable, int value) {
    final domain = domains[variable.id];
    if (value >= domain.max) return true;
    if (value < domain.min) return false;
    
    return setDomain(variable, domain.withUpperBound(value));
  }

  /// Removes a specific value from a variable's domain.
  bool removeValue(IntVar variable, int value) {
    final domain = domains[variable.id];
    if (!domain.contains(value)) return true;
    if (domain.size == 1) return false;
    
    return setDomain(variable, domain.remove(value));
  }

  /// Removes multiple values from a variable's domain.
  bool removeValues(IntVar variable, List<int> values) {
    final domain = domains[variable.id];
    final newValues = domain.values.where((v) => !values.contains(v)).toList();
    if (newValues.isEmpty) return false;
    if (newValues.length == domain.values.length) return true;
    
    return setDomain(variable, Domain.fromValues(newValues));
  }

  /// Watches a variable for domain changes.
  void watch(IntVar variable, Propagator propagator) {
    if (!_watchers[variable.id].contains(propagator)) {
      _watchers[variable.id].add(propagator);
    }
  }

  /// Notifies all watchers of a variable that its domain has changed.
  void _notifyWatchers(IntVar variable) {
    for (final watcher in List.from(_watchers[variable.id])) {
      watcher.registerWith(_queue);
    }
  }

  /// Gets the number of variables.
  int get numVariables => _numVariables;

  /// Gets the propagation queue.
  PropagationQueue get queue => _queue;
}
