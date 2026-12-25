# Uganda customs tariff agent: implementation plan

This is the working source of truth, taken from the 23 December 2026 build and learning plan. If code and this document disagree, fix one of them in the same pull request.

Values marked proposed are starting points to confirm after the first baseline run.

## Product

The agent takes a plain product description and returns the 8-digit East African tariff code, Uganda’s import duty and taxes, and the legal text behind them. When it lacks a deciding fact it asks one question. When it cannot be sure, it refers the user to a licensed customs agent.

The project has two goals: a working product, and hands-on practice in data ingestion, chunking, retrieval and LLM engineering.

Talk to at least three clearing agents or importers before claiming that small importers are the main users. The cases found so far involve established companies.

### Version 1 scope

In:

- Goods imported into Uganda for home use from outside the EAC
- Text descriptions in English
- 8-digit code from the EAC Common External Tariff 2022
- Duty, VAT, withholding tax, infrastructure levy, declaration fee
- User enters the customs value
- Advice with evidence

Out:

- Transit, re-export, EAC-origin goods and other trade agreements
- Photos, invoices, Luganda or Swahili
- Codes for any other country
- Excise duty, environmental levy, exemptions: flagged, not calculated
- Working out the customs value
- Filing declarations or acting for an importer

### Requirements

| ID | Requirement |
| --- | --- |
| R1 | Return exactly one outcome: `answer`, `ask` or `refer` |
| R2 | An answer contains an 8-digit code that exists in the stored tariff |
| R3 | Every answer quotes the tariff line and at least one supporting rule, note or line |
| R4 | Show the closest rejected code and why it was rejected |
| R5 | The rate comes from stored data for a stated date, never from the model |
| R6 | Code, not the model, does the tax arithmetic |
| R7 | Ask at most three questions per case, one at a time (proposed) |
| R8 | Refer when evidence conflicts, confidence is low or the goods are out of scope |
| R9 | Every answer shows the tariff edition, gazette and date used |
| R10 | Every run is traced with steps, tokens, cost and time |
| R11 | A run stops at 12 model calls, retries included, or the cost cap, then refers (proposed) |
| R12 | Every model reply is validated against a schema before any code uses it |
| R13 | Every trace records the prompt version, model, chunker version and embedding model |
| R14 | Personal details are masked before text reaches the model or the trace store |

### Success

1. No invented codes and no uncited answers on the test set.
2. All tax calculation tests pass.
3. Each retrieval stage is measured against the one before it.
4. The final agent beats the no-retrieval baseline at 8 digits, with a confidence interval published.
5. Wrong answers fall as referrals rise, shown on a chart.
6. Every skill in the skills map has its proof committed to the repository.

Set the accuracy target after milestone M3.

## Architecture

The model handles language: reading descriptions, comparing candidates and explaining. Ordinary code handles everything that must be exact: which codes exist, which rate applies and how the tax adds up.

| Component | Job | Technology |
| --- | --- | --- |
| API | Validate input, enforce limits, return the outcome | FastAPI, Pydantic |
| Redaction | Mask personal details before the model and traces see them | Pattern rules in Python |
| Workflow | Run the four steps and keep case state | Plain Python, no agent framework |
| Model client | Prompts, schemas, validation, retry, fallback, cost | Provider SDK behind our own interface |
| Retrieval | Keyword, vector and combined search, then reranking | Postgres full-text search, pgvector |
| Rate engine | Pick the rate for a code and date, calculate taxes | Pure Python using Decimal |
| Ingestion | Turn PDFs into checked rows, chunks and vectors | Command-line jobs with saved source hashes |
| Evaluation | Score any version on fixed datasets | Command-line tool, also run in CI |
| Interface | Simple web page and CLI | Server-rendered page |

### One request

1. The API checks length, language and limits, masks personal details, then creates a case and a trace.
2. Understand first triages the request. Out-of-scope or hostile requests stop here. It then turns the description into facts.
3. Retrieve finds candidate headings, then their notes and 8-digit lines, then similar older rulings.
4. Decide applies the General Interpretation Rules in order and compares at least two candidates.
5. If a missing fact would change the code, the agent asks about that fact and waits.
6. Verify checks in code that the code exists, quotes match stored text and the rate covers the date.
7. A failed check gets one retry with the error. A second failure becomes a referral.
8. The rate engine adds the taxes, and the API returns the outcome with its sources.

## Data

Rows are the truth for codes and rates. Chunks exist only to help find them.

Keep source PDFs and full parsed copies out of Git. Store codes as text so leading zeros survive.

### Tables

| Table | Key fields |
| --- | --- |
| source_document | id, title, url, edition, published_on, sha256, fetched_at |
| tariff_line | code, heading, parent_code, description, unit, base_rate_type, base_rate, specific_amount, specific_unit, edition, source_id, page |
| legal_note | scope (rule, section, chapter, subheading), scope_id, text, edition, source_id, page |
| rate_measure | code, country, product_wording, rate_type, rate, specific_amount, specific_unit, valid_from, valid_to, source_id, page, reviewed_by |
| ruling | reference, issued_on, description, code, country, dataset_split, source_id |
| chunk | id, kind, source_id, edition, doc_title, section, subsection, chapter, heading, code, chunk_index, parent_chunk_id, page, text, search_text, content_hash, chunker_version |
| chunk_embedding | chunk_id, embedding_model, dimensions, embedding, created_at |
| prompt_version | name, version, sha256, model, schema_name, created_at |
| case_session | id, description (masked), facts, questions_asked, status, outcome, created_at |
| trace_step | case_id, step, tool, input, output, model, prompt_version, tokens, cost, duration_ms, attempt, error |
| eval_run | id, git_commit, config, dataset_version, metrics, created_at |

`tariff_line.specific_amount` and `specific_unit` hold mixed duties such as “75% or USD 345/MT, whichever is higher”. Vectors live in `chunk_embedding`, so two embedding models can share the same chunks.

Kenyan rulings are evidence of how Kenya classified a similar product. They do not bind URA.

Do not use or paste WCO Explanatory Notes.

## Rates and taxes

`resolve_rate` follows this order:

1. Find a Uganda measure for the code that is valid on the date. If one exists, use it.
2. Otherwise use the base rate from the tariff edition in force.
3. If the base rate is marked SI, read Schedule 2.
4. If two measures overlap, or none can be confirmed, return an error and refer.

The original plan’s worked example, on a customs value of UGX 10,000,000 at 25% duty, is:

| Charge | Rate | Calculated on | UGX |
| --- | --- | --- | --- |
| Import duty | From `resolve_rate` | Customs value | 2,500,000 |
| VAT | 18% | Customs value + duty | 2,250,000 |
| Withholding tax | 6%, unless exempt | Customs value | 600,000 |
| Infrastructure levy | 1.5%, with exemptions | Customs value | 150,000 |
| Import declaration fee | 1%, with exemptions | Customs value | 100,000 |
| Total |  |  | 5,600,000 |

Do not treat that total as frozen. See [0002. Hold the tax engine](decisions/0002-tax-engine-holds.md).

## Branches

Feature work merges to `develop`. `main` is the release branch. See [0001. Use develop as the merge branch](decisions/0001-branches.md).

## Roadmap

Do not start a milestone until the previous gate passes.

| Milestone | Work |
| --- | --- |
| M0 Foundation | Repository, database, CI, model client, prompts, schemas, redaction |
| M1 Ingestion | PDFs to checked rows to chunks and vectors |
| M2 Rates | `resolve_rate` and `calculate_taxes` in plain code |
| M3 Evaluation | Scoring tool and two baselines |
| M4 Retrieval | Keyword, vector, chunking comparison, fusion, reranking |
| M5 Workflow | First end-to-end command-line version |
| M6 Ask, refer and safety | Questions, referrals, injection tests |
| M7 Agent | Optional tool-choosing version |
| M8 Release | Web page, deployment, public report |

The first useful demo is M5. If time runs short, finish M6 and M8 and leave M7 for later.

## Issues

Build one issue at a time. T1 to T23 cover the product. T24 to T34 cover the added skills.

### M0

| ID | Issue | Done when | Needs |
| --- | --- | --- | --- |
| T1 | Create the project skeleton and CI | Lint, tests and health check pass | None |
| T2 | Add Postgres, pgvector and migrations | Tables match this document | T1 |
| T3 | Add the model client with retries, cost and traces | Tests use a fake model | T1 |
| T24 | Add versioned prompt files | Each trace names its prompt version | T3 |
| T25 | Add schemas, validation, repair and fallback | Each failure in the retry table is tested | T3 |
| T26 | Mask personal details | The redaction set is scored, and tariff codes survive | T3 |

### Later issues

T4 download sources. T5 parse tariff lines. T6 parse rules and notes. T7 load Uganda measures. T10 load Kenyan rulings. T30 build chunks. T32 embed chunks. T8 `resolve_rate`. T9 `calculate_taxes`. T11 scoring tool. T12 stages 0 and 1. T29 run agreement. T13 keyword search. T14 vector search. T31 compare chunking. T15 fusion and reranking. T16 extract facts. T33 fact-based queries. T27 triage. T17 decide. T18 verify. T19 ask and refer. T28 injection set. T20 tool-choosing agent. T34 optional LangGraph lab. T21 API and web page. T22 deploy. T23 publish results.

T7, T8 and T9 stay blocked by decision 0002.

## Open questions

- Which exact dates do the June 2026 measures start and end?
- Does the June 2025 tariff file already include any one-year Uganda rates?
- Are the infrastructure levy and declaration fee part of the VAT base?
- Does URA offer advance rulings to small importers?
- Will KRA allow its rulings to be reused in a public dataset?
- Which models and monthly budget will we use?
- Which embedding model joins `all-MiniLM-L6-v2` in the comparison?
- What is the final product name?
