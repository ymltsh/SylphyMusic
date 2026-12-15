/// Compile-time markers for the Root adapter generator. No runtime registry.
enum RootContract { module, base, model }

const rootModule = RootContract.module;
const rootBase = RootContract.base;
const rootModel = RootContract.model;
