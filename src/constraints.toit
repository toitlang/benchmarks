// Copyright (C) 2026 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the LICENSE file.

/**
An incremental solver for constraints between variables, like the ones in user
  interfaces and spreadsheets.

A constraint can be satisfied in more than one way. For example, 'a + b = c' can
  determine any of its three variables from the other two. The solver matches
  each constraint with a variable that it determines, and each variable is
  determined by at most one constraint. If there are too many constraints, the
  weakest ones aren't satisfied.

That makes adding a constraint a search for an augmenting path in a bipartite
  graph: the new constraint takes a variable from another constraint, which takes
  one from yet another constraint, until one of them finds a free variable, or
  one that a weaker constraint has to give up.

The benchmark has many small virtual methods, blocks, lists of different kinds of
  objects, and objects that point to each other.
*/

STRENGTH-WEAK     ::= 1
STRENGTH-MEDIUM   ::= 2
STRENGTH-STRONG   ::= 3
STRENGTH-REQUIRED ::= 4

class Variable:
  value/int := ?
  // All the constraints on this variable.
  constraints/List ::= []
  // The constraint that determines the value. It is null if the variable is free.
  source/Constraint? := null

  // The last search that found this variable, and the constraint it came from.
  search/int := 0
  found-by/Constraint? := null

  constructor .value=0:

abstract class Constraint:
  strength/int
  // The variable this constraint determines. It is null if the constraint isn't satisfied.
  target/Variable? := null

  // The number of constraints that must run before this one in the plan that
  // the solver is making.
  waiting/int := 0
  plan/int := 0

  constructor .strength:

  /** Calls the $block with all the variables. The constraint can determine any of them. */
  abstract do-variables [block] -> none

  /** Computes the value of the $target from the other variables. */
  abstract execute -> none

/** Keeps the value that a variable has. */
class Stay extends Constraint:
  variable/Variable

  constructor .variable --strength/int=STRENGTH-WEAK:
    super strength

  do-variables [block] -> none:
    block.call variable

  execute -> none:

/** Gives a variable a value from the outside. */
class Edit extends Constraint:
  variable/Variable
  value/int := ?

  constructor .variable --strength/int=STRENGTH-STRONG:
    value = variable.value
    super strength

  do-variables [block] -> none:
    block.call variable

  execute -> none:
    variable.value = value

/** Keeps two variables equal. */
class Equal extends Constraint:
  a/Variable
  b/Variable

  constructor .a .b --strength/int=STRENGTH-REQUIRED:
    super strength

  do-variables [block] -> none:
    block.call a
    block.call b

  execute -> none:
    if identical target a: a.value = b.value
    else: b.value = a.value

/** Keeps 'a + b = sum'. */
class Sum extends Constraint:
  a/Variable
  b/Variable
  sum/Variable

  constructor .a .b .sum --strength/int=STRENGTH-REQUIRED:
    super strength

  do-variables [block] -> none:
    block.call sum
    block.call b
    block.call a

  execute -> none:
    if identical target sum: sum.value = a.value + b.value
    else if identical target b: b.value = sum.value - a.value
    else: a.value = sum.value - b.value

class Solver:
  unsatisfied_/List := []
  searches_/int := 0
  plans_/int := 0

  /** Adds the $constraint and updates the values that depend on it. */
  add constraint/Constraint -> none:
    constraint.do-variables: | variable/Variable | variable.constraints.add constraint
    if satisfy_ constraint: return
    if constraint.strength == STRENGTH-REQUIRED: throw "Can't satisfy a required constraint"
    unsatisfied_.add constraint

  /** Removes the $constraint, so weaker ones can be satisfied instead of it. */
  remove constraint/Constraint -> none:
    constraint.do-variables: | variable/Variable | variable.constraints.remove constraint
    if not constraint.target:
      unsatisfied_.remove constraint
      return
    constraint.target.source = null
    constraint.target = null
    candidates := unsatisfied_
    unsatisfied_ = []
    candidates.sort --in-place: | a/Constraint b/Constraint | b.strength.compare-to a.strength
    candidates.do: | candidate/Constraint |
      if not satisfy_ candidate: unsatisfied_.add candidate

  /**
  Returns the satisfied constraints that depend on the $roots, and the roots, in
    an order where each constraint comes after the ones that determine its inputs.
  */
  plan roots/List -> List:
    plans_++
    id := plans_
    reached := []
    roots.do: | root/Constraint |
      root.plan = id
      root.waiting = 0
      reached.add root
    for i := 0; i < reached.size; i++:
      do-dependents_ reached[i]: | dependent/Constraint |
        if dependent.plan != id:
          dependent.plan = id
          dependent.waiting = 0
          reached.add dependent
        dependent.waiting++

    result := reached.filter: | constraint/Constraint | constraint.waiting == 0
    for i := 0; i < result.size; i++:
      do-dependents_ result[i]: | dependent/Constraint |
        dependent.waiting--
        if dependent.waiting == 0: result.add dependent
    if result.size != reached.size: throw "The constraints depend on each other"
    return result

  do-dependents_ constraint/Constraint [block] -> none:
    constraint.target.constraints.do: | dependent/Constraint |
      if dependent.target and not identical dependent constraint: block.call dependent

  /**
  Finds a variable that the $constraint can determine, and returns whether there
    was one.

  Takes the closest free variable, or if there is none, the closest one of those
    that the weakest constraint determines. That constraint must be weaker than
    the new one.
  */
  satisfy_ constraint/Constraint -> bool:
    best := search_ constraint
    if not best: return false
    loser := best.source
    if loser:
      loser.target = null
      unsatisfied_.add loser

    // Move each constraint on the path to the next variable.
    changed := []
    variable/Variable? := best
    while variable:
      mover := variable.found-by
      next := mover.target
      mover.target = variable
      variable.source = mover
      changed.add mover
      variable = next
    execute (plan changed)
    return true

  search_ constraint/Constraint -> Variable?:
    searches_++
    id := searches_
    best/Variable? := null
    best-strength := constraint.strength
    pending := [constraint]
    for i := 0; i < pending.size; i++:
      current/Constraint := pending[i]
      current.do-variables: | variable/Variable |
        if variable.search != id:
          variable.search = id
          variable.found-by = current
          source := variable.source
          if not source: return variable
          if source.strength < best-strength:
            best = variable
            best-strength = source.strength
          pending.add source
    return best

  static execute plan/List -> none:
    plan.do: | constraint/Constraint | constraint.execute

/** Sets the $variable to each of the values below $count, and calls the $block after each. */
edit solver/Solver variable/Variable --count/int [block] -> none:
  edit := Edit variable
  solver.add edit
  plan := solver.plan [edit]
  count.repeat: | value/int |
    edit.value = value
    Solver.execute plan
    block.call value
  solver.remove edit

/**
A long chain of equal variables.

Editing one end and then the other turns all the constraints around.
*/
chain-test size/int -> int:
  solver := Solver
  variables := List size: Variable
  (size - 1).repeat: solver.add (Equal variables[it] variables[it + 1])
  solver.add (Stay variables.last)
  result := 0
  [variables.first, variables.last].do: | variable/Variable |
    other/Variable := (identical variable variables.first) ? variables.last : variables.first
    edit solver variable --count=20: | value/int |
      if other.value != value: throw "The chain is broken"
      result += other.value
  return result

/**
A row of panels with gaps between them.

Dragging the border of a panel changes its width and moves the panels after it.
*/
layout-test size/int -> int:
  solver := Solver
  gap := Variable 2
  solver.add (Stay gap --strength=STRENGTH-MEDIUM)
  lefts := List size: Variable
  widths := List size: Variable 10
  rights := List size: Variable
  solver.add (Stay lefts[0] --strength=STRENGTH-MEDIUM)
  size.repeat: | i/int |
    solver.add (Stay widths[i])
    if i > 0: solver.add (Sum rights[i - 1] gap lefts[i])
    solver.add (Sum lefts[i] widths[i] rights[i])
  if rights.last.value != size * 12 - 2: throw "The layout is wrong"

  result := 0
  for i := 0; i < size; i += size / 8:
    edit solver rights[i] --count=10: | value/int |
      if widths[i].value != value - lefts[i].value: throw "The panel has the wrong width"
      result += rights.last.value
  return result

/**
A tree where each node is the sum of its children.

Editing a leaf changes the nodes above it. Editing the root changes the leaf that
  has the weakest constraint, which can be anywhere in the tree.
*/
tree-test depth/int -> int:
  solver := Solver
  leaves := []
  root := build-tree_ solver depth leaves
  // One of the leaves is easier to change than the others.
  weakest := leaves.size * 2 / 3
  leaves.size.repeat: | i/int |
    solver.add (Stay leaves[i] --strength=(i == weakest ? STRENGTH-WEAK : STRENGTH-MEDIUM))
  total := leaves.reduce --initial=0: | sum/int leaf/Variable | sum + leaf.value
  if root.value != total: throw "The sum is wrong"

  result := 0
  for i := 0; i < leaves.size; i += 7:
    edit solver leaves[i] --count=3: result += root.value
  others := root.value - leaves[weakest].value
  edit solver root --count=10: | value/int |
    if leaves[weakest].value != value - others: throw "The wrong leaf changed"
    result += leaves[weakest].value
  return result

build-tree_ solver/Solver depth/int leaves/List -> Variable:
  if depth == 0:
    leaf := Variable leaves.size
    leaves.add leaf
    return leaf
  left := build-tree_ solver (depth - 1) leaves
  right := build-tree_ solver (depth - 1) leaves
  node := Variable
  solver.add (Sum left right node)
  return node

/** Runs the three tests and returns their results. */
run-constraints -> List:
  return [chain-test 400, layout-test 100, tree-test 6]

main:
  20.repeat:
    if run-constraints != [380, 55485, 40170]: throw "Wrong result"
  print run-constraints
