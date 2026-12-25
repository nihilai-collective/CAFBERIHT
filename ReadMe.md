# CAFBERIHT: Constexpresh Aggregated and Filtered Bases for Efficient Runtime Iteration of Heterogeneous Types

> ⚠️ **Important**: While this library is used internally at Nihilai Collective, 
> it is not representative of the totality of our inference architecture
> or associated internal implementations.

--- 

## What This Is
* A general purpose pattern for utilizing runtime-efficient heterogeneous type collections in C++20/23.

--- 

## Build-Time Efficiency & Scalability

One of the primary advantages of the CAFBERIHT pattern is the ability for it to scale to thousands of heterogeneous types without introducing runtime overhead, while also allowing for considerably reduced compilation overhead, when compared to something like std::tuple.

--- 

### Stress-Testing with `CAFBERIHT_WIDTH`

You can verify the stability and compile-time benefits of this pattern by building with different associated "base-type-counts" by running the following commands:

```bash
# Example: Stress-testing with 10,000 unique base classes
cmake -B build -DCAFBERIHT_WIDTH=10000
time cmake --build build --config Release

```

**Stuff to look for:**

* **The "Compile-Time Tax"**: With modern compilers, at 10,000 width, compilation may take several minutes (MSVC/CLANG), or in the case of GCC - many more minutes.
* **The "Runtime Dividend"**: The final executable remains small, typically under **300 KB**, also be sure to examine the asm, to see what was left behind.

--- 

## Why We're Open Sourcing This
We believe in sharing interesting, useful patterns with the rest of the programming community, 
in order to help it advance forward. This pattern has served us well and we want to share it with the rest of you.

--- 

## Getting Started
[Installation](Installation.md)  
[Compilation Times](Compilation_Times.md)  
[Whitepaper](Whitepaper.md)  

--- 

## Learn More About Nihilus

* [Website](https://nihilai-collective.net)