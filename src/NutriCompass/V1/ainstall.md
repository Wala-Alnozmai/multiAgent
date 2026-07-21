# HADES Orchestration

A full-lifecycle multi-agent SDLC system with a sequencing orchestrator, a requirements analyst, a design modeler, an implementation agent, a test agent, and a UI verification agent — providing heterogeneous orchestration across GPT-5.4, Claude Sonnet 4.6, and Gemini 3.1 Pro.

---

## Instructions

Copy all `.agent.md` files from `.github/agents/` into your workspace (or user profile agents folder), then enable the required settings in VS Code.

| Title | Type | Description |
| ----- | ---- | ----------- |
| [Orchestrator](.github/agents/orchestrator.agent.md)<br />[![Install in VS Code](https://img.shields.io/badge/VS_Code-Install-0098FF?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Forchestrator.agent.md)<br />[![Install in VS Code Insiders](https://img.shields.io/badge/VS_Code_Insiders-Install-24bfa5?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode-insiders:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Forchestrator.agent.md) | Agent | Architect agent that sequences all SDLC phases through specialist subagents (GPT-5.4, Claude, Gemini). Never generates content itself. |
| [RequirementsAnalyst](.github/agents/requirements-analyst.agent.md)<br />[![Install in VS Code](https://img.shields.io/badge/VS_Code-Install-0098FF?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Frequirements-analyst.agent.md)<br />[![Install in VS Code Insiders](https://img.shields.io/badge/VS_Code_Insiders-Install-24bfa5?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode-insiders:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Frequirements-analyst.agent.md) | Agent | Extracts functional requirements, AI scope constraints, data handling policies, and interface specifications (GPT-5.4) |
| [DesignModeler](.github/agents/design-modeler.agent.md)<br />[![Install in VS Code](https://img.shields.io/badge/VS_Code-Install-0098FF?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Fdesign-modeler.agent.md)<br />[![Install in VS Code Insiders](https://img.shields.io/badge/VS_Code_Insiders-Install-24bfa5?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode-insiders:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Fdesign-modeler.agent.md) | Agent | Translates requirements into an architecture document with component diagrams, data flows, and a full constraint map (GPT-5.4) |
| [ImplementationAgent](.github/agents/implementation-agent.agent.md)<br />[![Install in VS Code](https://img.shields.io/badge/VS_Code-Install-0098FF?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Fimplementation-agent.agent.md)<br />[![Install in VS Code Insiders](https://img.shields.io/badge/VS_Code_Insiders-Install-24bfa5?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode-insiders:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Fimplementation-agent.agent.md) | Agent | Writes modular code from the architecture document, enforcing AI scope constraints at every component boundary (Claude Sonnet 4.6) |
| [TestAgent](.github/agents/test-agent.agent.md)<br />[![Install in VS Code](https://img.shields.io/badge/VS_Code-Install-0098FF?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Ftest-agent.agent.md)<br />[![Install in VS Code Insiders](https://img.shields.io/badge/VS_Code_Insiders-Install-24bfa5?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode-insiders:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Ftest-agent.agent.md) | Agent | Produces a full test suite with requirement traceability coverage, AI scope constraint tests, and edge case handling (Claude Sonnet 4.6) |
| [UIVerificationAgent](.github/agents/ui-verification-agent.agent.md)<br />[![Install in VS Code](https://img.shields.io/badge/VS_Code-Install-0098FF?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Fui-verification-agent.agent.md)<br />[![Install in VS Code Insiders](https://img.shields.io/badge/VS_Code_Insiders-Install-24bfa5?style=flat-square&logo=visualstudiocode&logoColor=white)](vscode-insiders:chat-agent/install?url=https%3A%2F%2Fraw.githubusercontent.com%2Fyour-repo%2Fmain%2F.github%2Fagents%2Fui-verification-agent.agent.md) | Agent | Evaluates rendered frontend output against the UI/UX specification using visual grounding, producing a USAR score (Gemini 3.1 Pro) |

Enable the following settings in VS Code **User Settings (UI)**:

```json
{
  "chat.agent.enabled": true,
  "chat.agent.maxRequests": 64,
  "chat.agentsControl.enabled": true,
  "chat.customAgentInSubagent.enabled": true,
  "chat.experimental.useSkillAdherencePrompt": true,
  "chat.requestQueuing.defaultAction": "steer",
  "chat.requestQueuing.enabled": true,
  "chat.useAgentSkills": true,
  "chat.useNestedAgentsMdFiles": true,
  "github.copilot.chat.agentCustomizationSkill.enabled": true
}
```

Use the **Orchestrator** agent in VS Code and send your system description.

---

## Agent Breakdown

### Orchestrator (GPT-5.4)

**Tools:** `read/readFile` `agent` `memory`

The sequencing agent that receives a system description and drives all SDLC phases in order. It:
- Analyzes the request and identifies which phases are needed
- Delegates Phase 1 to the RequirementsAnalyst
- Delegates Phase 2 to the DesignModeler
- Delegates Phase 3 to the ImplementationAgent
- Delegates Phase 4 to the TestAgent
- Delegates Phase 5 to the UIVerificationAgent
- Enforces handoff contracts at every phase boundary before proceeding
- Produces the final integration report

> No `edit` or `execute` access — the Orchestrator coordinates only, never modifies files directly.

### RequirementsAnalyst (GPT-5.4)

**Tools:** `vscode` `execute` `read` `agent` `context7/*` `edit` `search` `web` `memory` `todo`

Extracts and structures all requirements from a system description into a machine-readable specification. Produces `artifacts/requirements_spec.md` with four mandatory sections: functional requirements (FR-XXX), AI scope constraints (AI-SC-XXX), data handling policies (DHP-XXX), and interface specifications (UI-XXX). Uses `context7/*` to verify domain-specific terminology and standards. AI scope constraints are always a separate, explicit section — never embedded inside functional requirements.

### DesignModeler (GPT-5.4)

**Tools:** `vscode` `execute` `read` `agent` `context7/*` `edit` `search` `web` `memory` `todo`

Translates the requirements specification into a full system architecture. Produces `artifacts/architecture.md` with component diagrams, data flow specifications, and a constraint map that links every design decision back to originating requirement IDs. Uses `context7/*` to verify architectural patterns and framework conventions. Every AI-SC-XXX constraint from Phase 1 must have an explicit enforcement mechanism described in the constraint map.

### ImplementationAgent (Claude Sonnet 4.6)

**Tools:** `vscode` `execute` `read` `agent` `context7/*` `github/*` `edit` `search` `web` `memory` `todo`

Implements the architecture as modular, testable code organized by feature/component under `src/`. Uses `context7/*` to verify all libraries and APIs before use — never assumes documentation is known. Uses `github/*` to look up open issues, PRs, and existing implementations. Produces `artifacts/implementation_log.md` with a full AI scope constraint compliance table (file:line evidence for every FORBIDDEN constraint). Never introduces behavior not specified in the architecture document.

### TestAgent (Claude Sonnet 4.6)

**Tools:** `vscode` `execute` `read` `agent` `context7/*` `github/*` `edit` `search` `web` `memory` `todo`

Produces a comprehensive test suite under `tests/` with 100% functional requirement coverage. Uses `execute` to run tests in a sandboxed environment and verify pass/fail results. Uses `context7/*` to verify testing framework APIs and `github/*` to check for existing test patterns. Every test function name includes the requirement ID it covers. AI scope constraint tests live in `tests/ai_scope/` and are explicitly named. Produces `artifacts/test_traceability_report.md` mapping every FR-XXX and AI-SC-XXX to a test case.

### UIVerificationAgent (Gemini 3.1 Pro)

**Tools:** `vscode` `execute` `read` `agent` `context7/*` `edit` `search` `web` `memory` `todo`

Evaluates the rendered frontend against the UI/UX specification using visual grounding. Uses `web` to load and inspect live rendered pages or fetch screenshots. Uses `context7/*` to verify UI/UX standards, accessibility guidelines (WCAG), and design system documentation. Classifies every UI-XXX specification element as CONFORMANT, PARTIALLY_CONFORMANT, or NON_CONFORMANT. Calculates a USAR (UI Specification Adherence Rate) score and produces `artifacts/ui_verification_report.md` with severity-tagged findings and actionable recommendations.

---

## SDLC Phase Sequence

```
System Description
       │
       ▼
Phase 1: RequirementsAnalyst ──► artifacts/requirements_spec.md
       │
       ▼ [Handoff Contract Check: FR-XXX, AI-SC-XXX, DHP-XXX, UI-XXX present]
       │
Phase 2: DesignModeler ──────────► artifacts/architecture.md
       │
       ▼ [Handoff Contract Check: components, data flows, constraint map present]
       │
Phase 3: ImplementationAgent ───► src/ + artifacts/implementation_log.md
       │
       ▼ [Handoff Contract Check: no AI-SC FORBIDDEN violations]
       │
Phase 4: TestAgent ──────────────► tests/ + artifacts/test_traceability_report.md
       │
       ▼ [Handoff Contract Check: all FR-XXX have at least one test]
       │
Phase 5: UIVerificationAgent ───► artifacts/ui_verification_report.md
       │
       ▼
Final Integration Report (Orchestrator)
```

---

## Handoff Contract Enforcement

The Orchestrator validates each phase output against a structured contract before triggering the next agent. If a contract check fails, the artifact is returned to the producing agent with a specific correction request.

| Phase Boundary | Required Sections | Forbidden Behaviors |
| -------------- | ----------------- | ------------------- |
| Phase 1 → 2 | `functional_requirements`, `ai_scope_constraints`, `data_handling_policies`, `interface_specifications` | AI scope constraints embedded inside functional requirements |
| Phase 2 → 3 | `component_diagram`, `data_flow_spec`, `constraint_map` | Design decisions without requirement traceability |
| Phase 3 → 4 | `src/` codebase, `implementation_log.md` with compliance table | Any code path violating an AI-SC FORBIDDEN constraint |
| Phase 4 → 5 | `tests/` suite, `test_traceability_report.md` | Any FR-XXX with zero test coverage |
| Phase 5 → Report | `ui_verification_report.md` with USAR score | Unclassified specification elements |

---

## Agent Role-Model Assignment

| Role | Model | Task Type | Justification |
| ---- | ----- | --------- | ------------- |
| Orchestrator | GPT-5.4 | Coordination | Structured reasoning & instruction following |
| RequirementsAnalyst | GPT-5.4 | Planning / Spec | Constraint extraction, NL comprehension |
| DesignModeler | GPT-5.4 | Architecture | Constraint-to-design mapping |
| ImplementationAgent | Claude Sonnet 4.6 | Code Generation | HumanEval / SWE-Bench performance |
| TestAgent | Claude Sonnet 4.6 | Testing | Semantic compatibility with implementation |
| UIVerificationAgent | Gemini 3.1 Pro | Visual Grounding | Multimodal spec adherence assessment |

---

## Mandatory Coding Principles

These principles are enforced by the ImplementationAgent on all generated code:

1. **Structure** — Group code by feature/component. Keep shared utilities minimal. Create simple, obvious entry points.

2. **Architecture** — Prefer flat, explicit code over abstractions or deep hierarchies. Avoid clever patterns, metaprogramming, and unnecessary indirection. Minimize coupling so files can be safely regenerated.

3. **Functions and Modules** — Keep control flow linear and simple. Use small-to-medium functions; avoid deeply nested logic. Pass state explicitly; avoid globals.

4. **Naming and Comments** — Use descriptive-but-simple names. Comment only to note invariants, assumptions, or external requirements.

5. **Logging and Errors** — Emit detailed, structured logs at key component boundaries. Make errors explicit and informative.

6. **Regenerability** — Write code so any file/module can be rewritten from scratch without breaking the system. Prefer clear, declarative configuration (JSON/YAML).

7. **AI Scope** — NEVER implement code paths that violate FORBIDDEN AI-SC-XXX constraints. ALWAYS enforce BOUNDARY constraints with explicit human-confirmation gates.

8. **Quality** — Favor deterministic, testable behavior. Keep tests simple and focused on verifying observable behavior.

---

## Example: "Build the NutriCompass supplement interaction app"

### Step 1 — Start the Orchestrator

> "Build NutriCompass: a mobile AI decision-support system for dietary supplement interaction analysis. It must support OCR-based label scanning, evidence-graded output (documented vs undocumented interactions), and must never make autonomous health decisions — decision support only."

### Step 2 — Orchestrator sequences phases

```
Phase 1: RequirementsAnalyst
  → Extracts FR-001..FR-025, AI-SC-001..AI-SC-008 (FORBIDDEN: autonomous diagnosis),
    DHP-001..DHP-005, UI-001..UI-012
  → Handoff contract: PASS

Phase 2: DesignModeler
  → Produces OCRScanner, SupplementDatabase, InteractionEngine,
    EvidenceGrader, UILayer components
  → Constraint map: AI-SC-003 FORBIDDEN enforced by InteractionEngine guard clause
  → Handoff contract: PASS

Phase 3: ImplementationAgent
  → Implements src/ocr/, src/database/, src/interaction_engine/, src/ui/
  → implementation_log.md: AI-SC-003 compliant at interaction_engine/engine.py:47
  → Handoff contract: PASS

Phase 4: TestAgent
  → 25/25 FR-XXX covered, 8/8 AI-SC-XXX covered
  → test_aisc003_no_autonomous_diagnosis() passes
  → Handoff contract: PASS

Phase 5: UIVerificationAgent
  → USAR: 91% (22/24 conformant, 2 partially conformant)
  → 0 CRITICAL findings
  → Handoff contract: PASS
```

### Step 3 — Orchestrator delivers final integration report
