# Customer Segmentation & Cohort Analysis

Which customers actually matter to an online retailer, and does the business keep the customers it wins? I worked through both questions on a real dataset of ~540,000 UK e-commerce transactions (the UCI Online Retail set) using RFM segmentation and cohort retention.

The short version: revenue is more lopsided than I expected going in. The top segment, "Champions," makes up about **30% of customers but ~73% of revenue**. Retention is a separate story. Almost all the customer loss happens in the first month, and whoever survives that mostly stays.

**View the full analysis (rendered):**

[Notebook 1 - RFM segmentation](https://nbviewer.org/github/Rishitav750/customer-segmentation-analysis/blob/main/notebooks/01_rfm_segmentation.ipynb) 

[Notebook 2 - Cohort retention](https://nbviewer.org/github/Rishitav750/customer-segmentation-analysis/blob/main/notebooks/02_cohort_retention.ipynb)

## The data

UCI Online Retail: every transaction from a UK-based online gift shop between December 2010 and December 2011. ~540k rows before cleaning, ~398k after. It's a genuinely messy real-world dataset, with cancellations, returns, and a big chunk of rows missing a customer ID. Download notes are in `data/README.md`.

## What I did

**Cleaning came first**, and the choices change the answer. I dropped rows with no CustomerID, since you can't segment an anonymous order. Cancellations (invoices starting with `C`) and returns and zero-price junk went too. That takes it from ~540k rows down to ~398k real purchases across 4,338 customers.

**RFM segmentation** (notebook 01): scored every customer on recency, frequency, and monetary value using quartiles, then rolled those into readable segments (Champions, Loyal, At Risk, Hibernating, and so on). I kept the segment rules simple and explainable on purpose, since a marketing stakeholder needs to be able to read the logic and agree with it.

**Cohort retention** (notebook 02): grouped customers by the month of their first purchase and tracked what fraction kept buying in each following month, then drew it as a retention heatmap.

SQL versions of both the RFM scoring and the cohort query are in `sql/segmentation.sql`.

## Headline results

| Segment | % of customers | % of revenue | Avg spend |
|---------|---------------|-------------|-----------|
| Champions | 30.4% | 73.0% | £4,933 |
| At Risk | 17.5% | 10.7% | £1,259 |
| Loyal | 14.1% | 5.7% | £827 |
| Can't Lose | 4.7% | 5.1% | £2,267 |
| Hibernating | 27.4% | 4.4% | £332 |
| Recent/Promising | 6.0% | 1.0% | £356 |

On retention: month-1 sits around 20%, then instead of decaying it flattens and drifts up to the mid-20s by months 3-6. The first month is where the customers leak; past that they're fairly sticky.

![Segment share](outputs/01_segment_share.png)
![Cohort retention](outputs/03_cohort_retention.png)

## What I'd do with this

Protect the Champions. They are the business, and they don't need discounts to keep buying. The recoverable money sits in "At Risk" and "Can't Lose" — customers who spent real money and then went quiet — so that's where win-back budget should go. And because the loss is concentrated in month one, the biggest lever isn't loyalty perks for veterans. It's a first-purchase follow-up that turns more one-time buyers into repeat buyers.

## Layout

```
data/      download instructions (CSV not committed)
sql/       RFM scoring + cohort retention in SQL
notebooks/ 01 = RFM segmentation, 02 = cohort retention
outputs/   charts
```

## Running it

```bash
pip install -r requirements.txt
# put online_retail.csv in data/ (see data/README.md)
jupyter notebook
```

Run 01, then 02.

## Caveats

One shop, 13 months. That's not enough to see year-over-year seasonality, and the newest cohorts have barely any follow-up window so their later retention numbers are thin. The segment thresholds are judgment calls too. I think they're sensible, but someone could reasonably draw the lines somewhere else.

Built with Python (pandas, numpy, matplotlib, seaborn) and SQL.
