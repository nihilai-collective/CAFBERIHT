# CAFBERIHT: zero-overhead heterogeneous collections in C++

Nihilai Collective Corp, December 2025, revised December 2026

CAFBERIHT is a pattern in C++ for composing a collection of heterogeneous types to allow for efficient runtime iteration over them, while also allowing for compile-time filtering over which ones are even "iterated" over.

It stands for Constexpresh Aggregated and Filtered Bases for Efficient Runtime Iteration of Heterogeneous Types, and it needs C++20.

## Where it came from

We discovered this while writing what we then called a hashtuple, which became a static constexpr array of function pointers. There was nothing wrong with it. Then we saw [`tuplet::tuple`](https://github.com/codeinred/tuplet), by codeinred on GitHub, which stores its contained values as a variadic collection of bases, and we realized you could derive from the contained value instead of storing it as a member. It just seemed cleaner, and compared to the array it retains full force-inlining.

The tag type, the `operator[](tag<I>)` overloads and `using bases::operator[]...;` all have counterparts in tuplet. We derive directly from the contained values while also adding a mechanism for iterating over each of the contained values with a compile-time filter. You can't derive from an `int`, so tuplet can hold one and CAFBERIHT can't.

## Why not use something else?

`std::tuple` seems to run a recursive compilation, and it stops compiling at roughly 200 bases on MSVC. With `std::tuple`, when compiling on default settings, GCC 16.2.1 stopped compiling at 1000 bases. Clang 24 hit its limit at 2000.

You should not use CAFBERIHT if you need runtime polymorphism.

## How it works

### The CRTP base

`core_elem_base` allows us to add an index which disambiguates from the possible "diamond inheritance" issue. Also it needs to know the derived type so you can cast to it properly from inside the class.

```cpp
template<auto index> using tag = std::integral_constant<uint64_t, static_cast<uint64_t>(index)>;

template<auto index, typename derived_type>
struct core_elem_base {
    constexpr decltype(auto) operator[](tag<index>) &       noexcept { return *static_cast<derived_type*>(this); }
    constexpr decltype(auto) operator[](tag<index>) const&  noexcept { return *static_cast<const derived_type*>(this); }
};
```

A component inherits from it:

```cpp
template<auto enum_value_new>
struct core_interface : core_elem_base<enum_value_new, core_interface<enum_value_new>> {
    uint64_t kernel_iteration_count{};
    static constexpr core_types enum_value{ enum_value_new };
};
```

### The aggregate

The collection inherits from every component and pulls all of their `operator[]` overloads into one set:

```cpp
template<typename... bases>
struct cafberiht : public bases... {
    using bases::operator[]...;
    static constexpr uint64_t size{ sizeof...(bases) };
    // ...
};
```

### Filtered operations

An operation is a mixin with a compile-time `filter()` and an `impl()`:

```cpp
template<typename base_type>
struct addition_mixin {
    static consteval bool filter() { return (static_cast<uint64_t>(base_type::enum_value) % 2) == 0; }
    static void impl(base_type&, volatile uint64_t& out) { out += rand(); }
};
```

To apply it, the aggregate folds over its bases and checks the filter with `if constexpr`:

```cpp
template<template<typename> typename mixin_type, typename... arg_types>
constexpr void impl(arg_types&&... args) noexcept {
    (impl_internal_filtered<mixin_type, bases>(args...), ...);
}

template<template<typename> typename mixin_type, typename base_type, typename... arg_types>
constexpr void impl_internal_filtered(arg_types&&... args) noexcept {
    if constexpr (mixin_type<base_type>::filter()) {
        mixin_type<base_type>::impl(*this, args...);
    }
}
```

A component that doesn't pass `filter()` does not get interacted with by the function that you execute over each of the contained bases when you iterate at runtime. We wanted this to easily select for different "interfaces" that we would execute over the contained bases.

## Runtime cost

We were 100% expecting the assembly to be identical to the hand-written version, mind you we were unsure. The assembly came out identical on GCC 16.2.1 and Clang 24, at `-O1`, `-O2` and `-O3`, for both the CAFBERIHT generated iteration and the hand-written version.

With 10 bases and only the 5 even ones passing the filter, this is what GCC makes of both:

```asm
call    rand
call    rand
call    rand
call    rand
call    rand
```

Instruction counts for `main`:

| Level | GCC, CAFBERIHT | GCC, hand-written | Clang, CAFBERIHT | Clang, hand-written |
|---|---|---|---|---|
| `-O0` | 35 | 74 | 29 | 59 |
| `-O1` | 62 | 62 | 65 | 65 |
| `-O2` | 62 | 62 | 65 | 65 |
| `-O3` | 62 | 62 | 65 | 65 |

At `-O0` nothing is inlined, so CAFBERIHT's `rand` calls are in separate functions and don't show up in `main`. We haven't run this on MSVC.

To reproduce it, run [`compare.sh`](compare.sh) with the compiler you want to check:

```bash
./compare.sh g++
```

## Compile time

One compile of `src/cafberiht_example.cpp` at `-O3` on an i9-14900KF, on Linux. The 10,000 column is a single run, the others are the median of five.

| Compiler | N = 100 | N = 1,000 | N = 10,000 |
|---|---|---|---|
| GCC 16.2.1 | 0.50 s | 2.53 s | 28 m 42 s |
| Clang 24 (25 December 2026 nightly) | 0.53 s | 1.56 s | 1 m 48 s |

![Compile time vs. component count](compile_scaling.png)

We think GCC needs to seriously examine the way their compiler handles flat variadic base collections. When we first tried 10,000 we had no idea how long it would take, so we set it and forgot it, and came back to see it having taken 54m on GCC 14.2. That was probably two compiles, since our CMake build also dumps the assembly.

We use up to roughly 120 bases and could see it going up to roughly 300 for complex MoE models. We would say if you can tolerate the compile times/binary bloat and it earns its keep, use as many as you like.

## What the type system enforces

Every index has to be unique. Make sure you use the "variadic incrementing" system from `src/cafberiht_example.cpp` for collecting the base classes, to ensure proper contiguous base indices:

```cpp
template<typename enum_type, typename aggregator_type, template<enum_type, typename...> typename base_type, size_t... indices>
struct get_cafberiht_array<enum_type, aggregator_type, base_type, std::index_sequence<indices...>> {
    using type = cafberiht<base_type<static_cast<enum_type>(aggregator_type::values[indices])>...>;
};
```

Ten components with one `uint64_t` each take 80 bytes, but the size would still be an issue if you were storing each of these "bases" any other way. Ten empty ones take 1 byte in total on GCC 16.2.1 and Clang 24.

An out-of-range index fails to compile, and the error prints the index so you can easily identify which of the bases is causing problems. This is `get_core_by_index<2223>()` with 10 components on GCC:

```
error: incomplete type 'static_assert_printer_impl<
        cafberiht_errors::get_core_by_index_oob,
        error_printer_val_inserter<2223> >' used in nested name specifier
```

Copyright 2026 Nihilai Collective Corp. Licensed under the MIT License.
