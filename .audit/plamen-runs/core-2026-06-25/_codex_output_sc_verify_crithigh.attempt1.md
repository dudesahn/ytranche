H-01: CONTESTED | [CODE-TRACE] | Zero-supply tranches can receive realized `pendingExcess` before any shares exist, and Yearn's zero-supply mint path prices the first deposit at 1:1 against those pre-existing assets.

H-03: CONTESTED | [CODE-TRACE] | `Authorizer` governance handoff revokes the old global governor, but each tranche keeps an immutable constructor-time `GOVERNANCE` that still exclusively controls `setHook()`.

H-04: CONTESTED | [CODE-TRACE] | Tranche-critical Yearn mutators remain gated by tranche-local `onlyManagement`, so central `Authorizer` governance changes do not retake those controls.