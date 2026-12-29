# abap-prc-demo

Examples for the [ABAP Processing Center (ABAP-PRC)](https://github.com/brandeis-consulting/abap-prc). They show
where ABAP-PRC pays off – and where not.

> **Not for productive systems.** The demos create their own tables, apps, jobs and test data; the init classes
> delete and rebuild that data. Install them in a development system.

## Installation

Prerequisite: the core repository [abap-prc](https://github.com/brandeis-consulting/abap-prc) of the same version.

Check *Demos* when you install ABAP-PRC with the installation kit
([quickstart](https://github.com/brandeis-consulting/abap-prc#quickstart-install-abap-prc)). The kit installs
this repository into `ZABAP_PROCESSING_CENTER_DEMO` with its apps, launchpad content and SU24 values.

Packages: `ZABAP_PRC_DEMO_AC` (ABAP Cloud, with the scenarios COMMON, MASS, BILLING, RFC_INBOUND, LOCAL_RAP_EVENT,
BAPI_RAP_AC, BAPI_JOB_AC, CONS_CHECK and the Fiori apps in `ZABAP_PRC_DEMO_FIORI_APPS`) and `ZABAP_PRC_DEMO_NAC`
(Standard ABAP). Every scenario package carries a knowledge transfer document (KTD): what it shows and how to try it.

Demo processes start with `DEMO_`. Restrict the periodic retry job of the core (parameter `S_PROC`) to your business
processes, otherwise it processes demo objects as well.

## Apps

| App | App ID | Service binding |
| --- | --- | --- |
| Demo: Business Partner | `abap.demo.processingcenter.demobupa` | `ZUI_PRC_DEMO_BUPA_O4` |
| Demo: Material | `abap.demo.processingcenter.demomaterial` | `ZUI_PRC_DEMO_MATERIAL_O4` |
| Demo: Equipment | `abap.demo.processingcenter.demoequi` | `ZUI_PRC_DEMO_EQUIPMENT_O4` |
| Demo: Inbound Equipment | `abap.demo.processingcenter.demoinbequi` | `ZUI_PRC_DEMO_INBOUNDEQUI_O4` |
| Demo: Service Contracts | `abap.demo.processingcenter.demosrvctr` | `ZUI_PRC_DEMO_SRVCTR_O4` |

The scenarios *BAPIs in RAP* use the service bindings `ZUI_PRC_DEMO_BR_ACTION_O4`, `ZUI_PRC_DEMO_BR_PPPRC_O4`,
`ZUI_PRC_DEMO_BR_SQLSAVE_O4`, `ZUI_PRC_DEMO_BR_PERSIST_O4`, `ZUI_PRC_DEMO_BR_PPSAVE_O4`.

Monitoring happens in the apps of the core: Processed Object, Processed Message, Run.

## Scenarios

| Scenario | Shows |
| --- | --- |
| **The smallest process** | one class to start with, no demo data needed: run `ZCL_PRC_DEMO_FIRST_PROCESS` (F9 in ADT), then find object `4711` in *Processed Object* |
| **Rate adjustment run** (service contracts) | the standard example for mass runs: a mass run with selection, progress and result, started from the Service Contracts app or as an application job; can run as a **simulation** (checkbox "Simulation", `P_SIM`) |
| **Billing run** (service contracts) | a mass run with an error that is final (total above the approval limit: the object is finished with the error, no retry) and an error that can be corrected (check the contract, then resume); started as an application job with the template `ZAJT_PRC_DEMO_BILLING_RUN` |
| **Service contract consistency check** | expected errors as **findings**, a run over all unreleased contracts, check and release from the app |
| **Equipment via RFC (inbound)** | a **staging table** with ABAP-PRC behind it (the sender is simulated, the RFC call itself is not part of the demo): every received record is stored and gets its processed object in the same commit; the app searches the records, shows their processing, and lets you correct a wrong record and resume it |
| **Equipment assignment via a local RAP event** | an automated process triggered by an event; typically fails on a lock and is healed by the retry job. The step locks the contract and then checks that the item is still free. Its **payload** carries the criteria for the contract, and the step adds the contract and item it found |
| **BAPIs in RAP** | five scenarios: an action calls a BAPI, a BAPI as persistence, a follow-up document in the save, a chain of BAPIs with ABAP-PRC, ABAP SQL in the late save. Scenarios 1–3: a single BAPI in the RAP save – no ABAP-PRC; scenario 4: a chain of two BAPIs from the UI – with ABAP-PRC |
| **BAPIs in application jobs** | the same chain of BAPIs in a job, without and with ABAP-PRC side by side |

Each scenario except the smallest process has error types you can provoke. Why each case does or does not use ABAP-PRC:
[When to use](https://github.com/brandeis-consulting/abap-prc/blob/main/docs/when-to-use.md).

## Getting started

1. Initialize the demo data: run the class `ZCL_PRC_DEMO_ALL_INIT` (F9 in ADT). It deletes and rebuilds the data of
   all demos without asking, also changes you made to it; runs and processed objects of the mass runs and of the
   equipment assignment stay. If a part fails, the others still run and the last line in the console names
   it. Each part can also be run alone: `ZCL_PRC_DEMO_COMMON_INIT` (master data and service contracts),
   `ZCL_PRC_DEMO_CREATE_EQUI_INIT` (*Equipment via RFC*), `ZCL_PRC_DEMO_BR_INIT` (*BAPIs in RAP*),
   `ZCL_PRC_DEMO_BJ_INIT` (*BAPIs in application jobs*).
2. Watch a mass run and a process started by an event: follow
   [Getting started](https://github.com/brandeis-consulting/abap-prc/blob/main/docs/getting-started.md) with the apps
   *Demo: Equipment* and *Demo: Service Contracts*.
3. Correct an error: open the app *Demo: Inbound Equipment*. Four of the eight records have an error:

   | Record | Error |
   | --- | --- |
   | `INB0000003` | no serial number |
   | `INB0000004` | unknown category |
   | `INB0000005` | same serial number as `INB0000001` |
   | `INB0000006` | unknown superordinate equipment |

   Edit one, correct it, save, and choose *Resume Process*. The process continues at the failed step. The row under
   *Processing (ABAP-PRC)* opens the processed object with its steps and messages next to the record.
4. For every other scenario follow the KTD of its package.

## Authorizations

To see and resume a process from the demo apps, a user needs the app in the role menu and `ZPRC_PROC` 03 and 16 for the
process. PFCG proposes both.

| App | Process |
| --- | --- |
| *Demo: Inbound Equipment* | `DEMO_EQUI_TRANSITION` |
| *BAPIs in RAP*, scenario "Post-processing with ABAP-PRC" | `DEMO_BAPI_RAP` |

Without 16, *Resume Process* is not available, without 03 also *Edit*. See
[Authorizations](https://github.com/brandeis-consulting/abap-prc/blob/main/docs/authorizations.md).

## License

[MIT](LICENSE)
