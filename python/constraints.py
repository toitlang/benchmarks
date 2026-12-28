# Copyright (C) 2026 Toit contributors.
# Use of this source code is governed by an MIT-style license that can be
# found in the LICENSE file.

# This is a port of src/constraints.toit to Python and MicroPython.

import sys
if sys.implementation.name == 'micropython':
  import utime
  def time_ms():
    return utime.ticks_ms()
else:
  import time
  def time_ms():
    return int(time.time() * 1000)

WEAK = 1
MEDIUM = 2
STRONG = 3
REQUIRED = 4

class Variable:
    def __init__(self, value=0):
        self.value = value
        self.constraints = []
        self.source = None
        self.search = 0
        self.found_by = None

class Constraint:
    def __init__(self, strength):
        self.strength = strength
        self.target = None
        self.waiting = 0
        self.plan = 0

class Stay(Constraint):
    def __init__(self, variable, strength=WEAK):
        super().__init__(strength)
        self.variable = variable

    def variables(self):
        return (self.variable,)

    def execute(self):
        pass

class Edit(Constraint):
    def __init__(self, variable, strength=STRONG):
        super().__init__(strength)
        self.variable = variable
        self.value = variable.value

    def variables(self):
        return (self.variable,)

    def execute(self):
        self.variable.value = self.value

class Equal(Constraint):
    def __init__(self, a, b, strength=REQUIRED):
        super().__init__(strength)
        self.a = a
        self.b = b

    def variables(self):
        return (self.a, self.b)

    def execute(self):
        if self.target is self.a:
            self.a.value = self.b.value
        else:
            self.b.value = self.a.value

class Sum(Constraint):
    def __init__(self, a, b, sum, strength=REQUIRED):
        super().__init__(strength)
        self.a = a
        self.b = b
        self.sum = sum

    def variables(self):
        return (self.sum, self.b, self.a)

    def execute(self):
        if self.target is self.sum:
            self.sum.value = self.a.value + self.b.value
        elif self.target is self.b:
            self.b.value = self.sum.value - self.a.value
        else:
            self.a.value = self.sum.value - self.b.value

def execute(plan):
    for constraint in plan:
        constraint.execute()

class Solver:
    def __init__(self):
        self.unsatisfied = []
        self.searches = 0
        self.plans = 0

    def add(self, constraint):
        for variable in constraint.variables():
            variable.constraints.append(constraint)
        if self.satisfy(constraint):
            return
        if constraint.strength == REQUIRED:
            raise Exception("Can't satisfy a required constraint")
        self.unsatisfied.append(constraint)

    def remove(self, constraint):
        for variable in constraint.variables():
            variable.constraints.remove(constraint)
        if constraint.target is None:
            self.unsatisfied.remove(constraint)
            return
        constraint.target.source = None
        constraint.target = None
        candidates = self.unsatisfied
        self.unsatisfied = []
        candidates.sort(key=lambda constraint: -constraint.strength)
        for candidate in candidates:
            if not self.satisfy(candidate):
                self.unsatisfied.append(candidate)

    def plan(self, roots):
        self.plans += 1
        id = self.plans
        reached = []
        for root in roots:
            root.plan = id
            root.waiting = 0
            reached.append(root)
        for constraint in reached:
            for dependent in constraint.target.constraints:
                if dependent.target is None or dependent is constraint:
                    continue
                if dependent.plan != id:
                    dependent.plan = id
                    dependent.waiting = 0
                    reached.append(dependent)
                dependent.waiting += 1
        result = [constraint for constraint in reached if constraint.waiting == 0]
        for constraint in result:
            for dependent in constraint.target.constraints:
                if dependent.target is None or dependent is constraint:
                    continue
                dependent.waiting -= 1
                if dependent.waiting == 0:
                    result.append(dependent)
        if len(result) != len(reached):
            raise Exception("The constraints depend on each other")
        return result

    def satisfy(self, constraint):
        best = self.search(constraint)
        if best is None:
            return False
        loser = best.source
        if loser is not None:
            loser.target = None
            self.unsatisfied.append(loser)
        changed = []
        variable = best
        while variable is not None:
            mover = variable.found_by
            next = mover.target
            mover.target = variable
            variable.source = mover
            changed.append(mover)
            variable = next
        execute(self.plan(changed))
        return True

    def search(self, constraint):
        self.searches += 1
        id = self.searches
        best = None
        best_strength = constraint.strength
        pending = [constraint]
        for current in pending:
            for variable in current.variables():
                if variable.search == id:
                    continue
                variable.search = id
                variable.found_by = current
                source = variable.source
                if source is None:
                    return variable
                if source.strength < best_strength:
                    best = variable
                    best_strength = source.strength
                pending.append(source)
        return best

def edit(solver, variable, count):
    edit = Edit(variable)
    solver.add(edit)
    plan = solver.plan([edit])
    for value in range(count):
        edit.value = value
        execute(plan)
        yield value
    solver.remove(edit)

def chain_test(size):
    solver = Solver()
    variables = [Variable() for i in range(size)]
    for i in range(size - 1):
        solver.add(Equal(variables[i], variables[i + 1]))
    solver.add(Stay(variables[-1]))
    result = 0
    for variable, other in ((variables[0], variables[-1]), (variables[-1], variables[0])):
        for value in edit(solver, variable, 20):
            if other.value != value:
                raise Exception("The chain is broken")
            result += other.value
    return result

def layout_test(size):
    solver = Solver()
    gap = Variable(2)
    solver.add(Stay(gap, MEDIUM))
    lefts = [Variable() for i in range(size)]
    widths = [Variable(10) for i in range(size)]
    rights = [Variable() for i in range(size)]
    solver.add(Stay(lefts[0], MEDIUM))
    for i in range(size):
        solver.add(Stay(widths[i]))
        if i > 0:
            solver.add(Sum(rights[i - 1], gap, lefts[i]))
        solver.add(Sum(lefts[i], widths[i], rights[i]))
    if rights[-1].value != size * 12 - 2:
        raise Exception("The layout is wrong")
    result = 0
    for i in range(0, size, size // 8):
        for value in edit(solver, rights[i], 10):
            if widths[i].value != value - lefts[i].value:
                raise Exception("The panel has the wrong width")
            result += rights[-1].value
    return result

def tree_test(depth):
    solver = Solver()
    leaves = []
    root = build_tree(solver, depth, leaves)
    weakest = len(leaves) * 2 // 3
    for i in range(len(leaves)):
        solver.add(Stay(leaves[i], WEAK if i == weakest else MEDIUM))
    if root.value != sum(leaf.value for leaf in leaves):
        raise Exception("The sum is wrong")
    result = 0
    for i in range(0, len(leaves), 7):
        for value in edit(solver, leaves[i], 3):
            result += root.value
    others = root.value - leaves[weakest].value
    for value in edit(solver, root, 10):
        if leaves[weakest].value != value - others:
            raise Exception("The wrong leaf changed")
        result += leaves[weakest].value
    return result

def build_tree(solver, depth, leaves):
    if depth == 0:
        leaf = Variable(len(leaves))
        leaves.append(leaf)
        return leaf
    left = build_tree(solver, depth - 1, leaves)
    right = build_tree(solver, depth - 1, leaves)
    node = Variable()
    solver.add(Sum(left, right, node))
    return node

def run_constraints():
    return (chain_test(400), layout_test(100), tree_test(6))

def main(iterations):
    start = time_ms()
    for i in range(iterations):
        if run_constraints() != (380, 55485, 40170):
            raise Exception("Wrong result")
    ms = (time_ms() - start) / iterations
    print("Constraints (%s) - time per iteration: %i ms" % (sys.implementation.name, ms))

if __name__ == '__main__':
    main(10)
