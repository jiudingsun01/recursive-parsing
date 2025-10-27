# Recursive Parsing

## Overview
- Multi-table recursive semantic parser that relies on Azure OpenAI's `o3` model to interpret natural language questions and produce BigQuery SQL.
- Automatically detects query complexity and recursively decomposes hard requests into sub-tasks with intermediate tables.
- Ships with integrated BigQuery client support for running SQL, creating temporary datasets, and cleaning up intermediate artifacts.
- Includes an LLM-powered schema summarizer to quickly describe large groups of tables.

## Project Layout
- `main.py`: entry point containing the full `MultiTableRecursiveSemanticParser` implementation and the sample driver.
- `utils.py`: home of the `TablesAnalyzer` helper and the `PandasToBigQuery` loading utilities.
- `spider2-lite.jsonl`: lite Spider Q&A dataset used by the sample workflow.
- `gold_tables.jsonl`, `gold/`: reference SQL, execution outputs, and table lists for Spider evaluation.
- `revursing-parsing-027e442c8b2c.json`, `spider-471218-77fec1ca4fcf.json`: default GCP service-account credentials (replace with your own or adjust permissions).
- `pyproject.toml`, `uv.lock`: dependency and environment declarations.

## Environment
- Python ≥ 3.10.
- Google Cloud project with BigQuery permissions (including dataset and table creation).
- Azure OpenAI subscription with access to the `o3` deployment.
- Use a virtual environment to isolate dependencies:

```bash
python -m venv .venv
source .venv/bin/activate  # On Windows: .venv\Scripts\activate
pip install -e .
```

If you rely on `uv`, run `uv pip install -e .`.

## Credentials & Configuration
- `AZURE_OPENAI_API_KEY`: read from the environment by default; you can pass an override when constructing the parser.
- BigQuery service-account JSON:
  - `MultiTableRecursiveSemanticParser` defaults to `revursing-parsing-027e442c8b2c.json` in the project root.
  - `TablesAnalyzer` defaults to `spider-471218-77fec1ca4fcf.json`.
  - Swap in your own credentials by placing the JSON in the root and updating the filename, or edit the `service_account.Credentials.from_service_account_file(...)` calls.
- Temporary dataset: the parser targets `spider-471218.temp_recursive_parser`. If it does not exist, the code attempts to create it—ensure the service account can manage datasets.

## Data Assets
The sample pipeline assumes the following files are present; replace them as needed:
- `spider2-lite.jsonl`: natural language questions plus referenced BigQuery tables.
- `gold_tables.jsonl`: gold table lists for each question.
- `gold/sql/*.sql`, `gold/exec_result/*.csv`: reference SQL statements and expected execution outputs.
- If some tables are not available in your project, adapt the filtering logic or provide alternative tables.

## Quick Start
```bash
python main.py
```

The default workflow (`main()`) performs these steps:
- Initialize the parser and load the Spider Lite dataset.
- Filter examples based on gold tables and execution artifacts.
- Iterate through each question:
  1. Generate table descriptions (requires BigQuery and Azure OpenAI access).
  2. Assess complexity:
     - Simple: create a single multi-table SQL statement and run it in BigQuery.
     - Complex: use the LLM to decompose the question, materialize an intermediate table, then solve the final query recursively.
  3. Persist SQL, results, and metadata under `./lite_result/o3/<instance_id>/` (create the directory or ensure write access).
- The script stops after the first successful example (`break`). Remove that line to process the full dataset.

Artifacts saved per example can include:
- `sql_query.sql` / `sub_query.sql`: final or intermediate SQL statements.
- `execution_results.csv` / `intermediate_results.csv`: BigQuery query outputs.
- `tables_used.json`, `decompositions.json`, `metadata.json`: table lists, decomposition metadata, and original sample info.

## Library Usage
```python
from main import MultiTableRecursiveSemanticParser

parser = MultiTableRecursiveSemanticParser(
    temp_dataset="temp_recursive_parser",
    project_id="your-gcp-project-id",
)

query = "Which customers placed more than 5 orders last month?"
tables = [
    "your-gcp-project.dataset.customers",
    "your-gcp-project.dataset.orders",
]

with parser:
    result_df = parser.solve_multi_table_query(
        query=query,
        tables=tables,
        output_dir="./outputs/sample_case",
    )
    print(result_df.head())
```

Key arguments:
- `query`: natural language request.
- `tables`: list of fully qualified BigQuery tables available to the solver.
- `output_dir`: optional directory for saving SQL, results, and intermediate metadata.

Leaving the context manager calls `parser.cleanup_intermediate_tables()` automatically; invoke it manually if needed.

## Table Analysis Utilities
`utils.py` exposes `TablesAnalyzer` for summarizing large sets of tables:
```python
from utils import TablesAnalyzer

analyzer = TablesAnalyzer(
    table_names=[
        "your-gcp-project.dataset.table_a",
        "your-gcp-project.dataset.table_b",
    ],
)

results = analyzer.describe_tables()
summary = analyzer.return_analysis_summary(results)
print(summary)
```
- Tables are grouped by schema signature, sample rows are fetched, and Azure OpenAI produces narrative descriptions.
- Results can be exported to JSON via `export_to_json`.

The `PandasToBigQuery` helper simplifies loading CSV files or DataFrames into BigQuery, which is handy for crafting test fixtures.

## FAQ
- **Insufficient BigQuery permissions**: grant the service account `BigQuery Data Editor` or higher, with dataset creation rights.
- **Azure OpenAI failures**: confirm the `o3` deployment exists in the same resource group and the key is available through `AZURE_OPENAI_API_KEY`.
- **Missing tables or mismatched schemas**: the sample flow assumes the referenced tables exist; tweak `check_for_table_availability` or point to your own tables.
- **Cost management**: both BigQuery queries and LLM calls incur charges—run against smaller datasets and limit iterations while developing.

## Development Tips
- Store secrets in a local `.env` file and `source` it before running the scripts.
- Swap the `query_openai_o3` implementation if you plan to experiment with alternative LLMs.
- To iterate over every example, remove the `break` in `main()` and add retry/backoff plus richer logging as needed.
