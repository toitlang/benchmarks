// Copyright (C) 2026 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the LICENSE file.

// Written for this project from the description of the fannkuch-redux task in the
// Computer Language Benchmarks Game, https://benchmarksgame-team.pages.debian.net/.

/**
Goes through all orders of a list of numbers.

If the first number is n, the first n + 1 numbers are reversed, until the first
  number is 0. The benchmark finds the order that needs the most of these flips.
*/
class Fannkuch:
  order_/List
  // The copy of the order that is flipped.
  work_/List

  // How many orders we have seen.
  orders/int := 0
  max-flips/int := 0
  // The number of flips is added for one order and subtracted for the next.
  checksum/int := 0

  constructor size/int:
    order_ = List size: it
    work_ = List size: 0

  run -> none:
    visit_ order_.size

  /** Goes through all orders of the first $size numbers, and ends with the one it started with. */
  visit_ size/int -> none:
    if size == 1:
      flips := count-flips_
      max-flips = max max-flips flips
      checksum += orders % 2 == 0 ? flips : -flips
      orders++
      return
    size.repeat:
      visit_ size - 1
      rotate_ size

  /** Moves the first number after the others of the first $size numbers. */
  rotate_ size/int -> none:
    first := order_[0]
    for i := 1; i < size; i++: order_[i - 1] = order_[i]
    order_[size - 1] = first

  count-flips_ -> int:
    work_.replace 0 order_
    flips := 0
    while work_[0] != 0:
      flip_ work_[0]
      flips++
    return flips

  /** Reverses the numbers up to and including the one at index $last. */
  flip_ last/int -> none:
    first := 0
    while first < last:
      number := work_[first]
      work_[first++] = work_[last]
      work_[last--] = number

main:
  fannkuch := Fannkuch 9
  fannkuch.run
  print [fannkuch.checksum, fannkuch.max-flips]
