# abap-prc-demo

Examples for the [ABAP Processing Center (ABAP-PRC)](https://github.com/brandeis-consulting/abap-prc). They show
where ABAP-PRC pays off – and where not.

> **Not for productive systems.** The demos create their own tables, apps, jobs and test data; the init classes
> delete and rebuild that data. Install them in a development system.

Beta, like the core – 1.0 is planned for 2026-12-31. The kit installs `main` – the latest release.

## Installation

Prerequisite: the core repository [abap-prc](https://github.com/brandeis-consulting/abap-prc) of the same version.

Check *Demos* when you install ABAP-PRC with the installation kit
([quickstart](https://github.com/brandeis-consulting/abap-prc#quickstart-install-abap-prc)). The kit installs
this repository into `ZABAP_PROCESSING_CENTER_DEMO` with its apps, launchpad content and SU24 values.

Packages: `ZABAP_PRC_DEMO_AC` (ABAP Cloud, with the scenarios COMMON, MASS, RFC_INBOUND, LOCAL_RAP_EVENT, BAPI_RAP_AC,
BAPI_JOB_AC, CONS_CHECK and the Fiori apps in `ZABAP_PRC_DEMO_FIORI_APPS`) and `ZABAP_PRC_DEMO_NAC` (Standard ABAP).
Every scenario package carries a knowledge transfer document (KTD): what it shows and how to try it.

Demo processes start with `DEMO_`. Restrict the periodic retry job of the core (parameter `S_PROC`) to your business processes, otherwise
it processes demo objects as well.

## Apps

| App | App ID | Service binding |
| --- | --- | --- |
| Demo: Business Partner | `abap.demo.processingcenter.demobupa` | `ZUI_PRC_DEMO_BUPA_O4` |
| Demo: Material | `abap.demo.processingcenter.demomaterial` | `ZUI_PRC_DEMO_MATERIAL_O4` |
| Demo: Equipment | `abap.demo.processingcenter.demoequi` | `ZUI_PRC_DEMO_EQUIPMENT_O4` |
| Demo: Service Contracts | `abap.demo.processingcenter.demosrvctr` | `ZUI_PRC_DEMO_SRVCTR_O4` |

The scenarios *BAPIs in RAP* use the service bindings `ZUI_PRC_DEMO_BR_ACTION_O4`, `ZUI_PRC_DEMO_BR_PPPRC_O4`,
`ZUI_PRC_DEMO_BR_SQLSAVE_O4`, `ZUI_PRC_DEMO_BR_PERSIST_O4`, `ZUI_PRC_DEMO_BR_PPSAVE_O4`.

Monitoring happens in the apps of the core: Processed Object, Processed Message, Run.

## Scenarios

| Scenario | Shows |
| --- | --- |
| **Rate adjustment run** (service contracts) | the standard example for mass runs: a mass run with selection, progress and result, started from the Service Contracts app or as an application job; can run as a **simulation** (checkbox "Simulation", `P_SIM`) |
| **Service contract consistency check** | expected errors as **findings**, a run over all unreleased contracts, check and release from the app |
| **Equipment via RFC (inbound)** | an automated process started by another system |
| **Equipment assignment via a local RAP event** | an automated process triggered by an event; typically fails on a lock and is healed by the retry job |
| **BAPIs in RAP** | five scenarios: an action calls a BAPI, a BAPI as persistence, a follow-up document in the save, a chain of BAPIs with ABAP-PRC, ABAP SQL in the late save. Scenarios 1–3: a single BAPI in the RAP save – no ABAP-PRC; scenario 4: a chain of two BAPIs from the UI – with ABAP-PRC |
| **BAPIs in application jobs** | the same chain of BAPIs in a job, without and with ABAP-PRC side by side |

Each scenario has error types you can provoke. Why each case does or does not use ABAP-PRC:
[When to use](https://github.com/brandeis-consulting/abap-prc/blob/main/docs/when-to-use.md).

## Getting started

1. Initialize the demo data: run the classrun `ZCL_PRC_DEMO_COMMON_INIT` (F9 in ADT). It deletes and rebuilds the
   demo tables.
2. Watch a process run: create an equipment in the app *Demo: Equipment*. A local RAP event handler creates a
   processed object of the process `DEMO_EQUI_ASSIGN_CONTRACT`, which assigns the equipment to a free service
   contract item. Open the app *Processed Object* and filter on the process. A locked contract fails the step; a
   resume or the retry job continues there.
3. A mass run: start the rate adjustment run from the app *Demo: Service Contracts* or with the job
   template `ZAJT_PRC_DEMO_ADJUST_RUN`, and follow it in the app *Run*.
4. For every other scenario follow the KTD of its package.

## License

[MIT](LICENSE)
