<div align="center">

# MultiAgent-EMSE

### Evaluating Multi-Agent Software Development for Replicating Software Applications: A Maintainability Comparison With Vibe Coding



</div>

---

## 📋 Overview

**MultiAgent-EMSE** is the companion repository for the paper *"Evaluating Multi-Agent Software Development For Replicating Software Application: A Maintainability Comparison With Vibe Coding"*. The study asks whether a structured, six-agent SDLC pipeline (Orchestrator, RequirementsAnalyst, DesignModeler, ImplementationAgent, TestAgent, UIVerificationAgent) can reconstruct a published, vibe-coded iOS application, and whether the resulting code differs in structural maintainability from the original.

Two published App Store applications, **NutriCompass** and **PartGuard**, are each reconstructed three times under progressively richer prompt grounding, and compared against longitudinal vibe-coded baselines captured over 12 daily snapshots.

- **V1** — vague system description
- **V2** — data-grounded system overview
- **V3** — V2 plus screenshots of the published app

Maintainability is scored with two study-defined composite metrics:

- **SSM** — Structural State Maintainability
- **SEM** — Structural Evolution Maintainability

## 🔬 Research Questions

- **RQ1** — To what extent can AI agents reconstruct a software system from progressively disclosed system knowledge?
- **RQ2** — How does the maintainability of AI-agent-generated software compare to that of the original vibe-coded application?

## 📊 Key Findings

- Feature coverage rises from **0.39** (vague) to **0.89** (data-grounded disclosure).
- Adding screenshots raises UI structural alignment from **0.28** to **0.89**.
- Multi-agent SSM stays stable across disclosure levels (NutriCompass **+3.5%**, PartGuard **‑0.1%**).
- Vibe-coded SSM declines by **50.3%** (NutriCompass) and **24.3%** (PartGuard) over the same interval.
- SEM patterns converge from the mid-stage onward.
- ⚠️ Favorable structural metrics do not establish human maintainability — the generated code was never written, read, or traced by a developer, and that comprehension gap is not captured by static metrics.

---

## 📁 Repository Structure

```
multiAgent-Repo/
│
├── 📄 multiagent_emse.pdf              # Full paper manuscript
├── 📄 README.md
│
├── 📂 agents/                          # Six-agent SDLC pipeline specifications
│   ├── orchestrator.agent.md
│   ├── requirements-analyst.agent.md
│   ├── design-modeler.agent.md
│   ├── implementation-agent.agent.md
│   ├── test-agent.agent.md
│   └── ui-verification-agent.agent.md
│
├── 📂 Prompt/                           # Progressive disclosure prompts (V1 → V3)
│   ├── MultiAgent 1 prompt.pdf/docx     # V1: vague description
│   ├── MultiAgent 2 prompt.pdf/docx     # V2: data-grounded overview
│   └── MultiAgent 3 prompt.pdf/docx     # V3: + published-app screenshots
│
├── 📂 src/                              # Reconstructed application source trees
│   ├── NutriCompass/{V1,V2,V3}          # Swift/Xcode project per disclosure level
│   └── PartGuard/{V1,V2,V3}             # Swift/Xcode project + sem.py / ssm.py
│
├── 📂 artifacts/                        # Per-phase SDLC outputs (six replication runs)
│   ├── MultiAgent 1/ MultiAgent 2/ MultiAgent 3/   # NutriCompass phase docs
│   └── PartGurd-V1/ PartGurd-v2/ PartGurd-V3/       # PartGuard phase docs
│
├── 📂 LOC/                              # Project-tree & line-of-code snapshots
│
└── 📂 results/                          # SSM / SEM metric spreadsheets
    ├── *_ssm_snapshots.xlsx             # Structural State Maintainability
    └── *_sem_intervals.xlsx             # Structural Evolution Maintainability
```

---

## 🎓 Citation

If you use this repository, please cite the accompanying paper:

```bibtex

```