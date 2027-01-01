# Retention Playbook

One page of actions tied to each RFM tier produced by `vw_rfm_segments`. Segment definitions live in `sql/04_rfm_segmentation.sql`; retention curves come from `vw_cohort_retention`.

## How to use this
1. Refresh `vw_rfm_segments` monthly.
2. Export the view to Excel and pivot customers, revenue and average order value by `segment`.
3. Run the action for any tier where the customer share is growing faster than the revenue share. That is the early signal of value leaking out of the base.

## Champions
Who they are: bought recently, buy often, spend the most.

Actions:
- Protect the relationship instead of discounting. Early access to new product lines and a named support contact outperform percentage-off offers with this group.
- Ask for a review or referral at the moment of their next order, when satisfaction is highest.
- Build a lookalike audience from this tier for acquisition. Their profile is the cheapest targeting signal you own.

Guardrail: do not send blanket promotions to Champions. It trains full-price buyers to wait for a discount.

## Loyal
Who they are: recent, moderately frequent buyers with room to grow.

Actions:
- Cross-sell into adjacent categories using what they already bought, not a generic catalogue blast.
- Introduce a small bundle or subscription option to raise frequency, which is the metric holding this tier back.
- Send a "you may also need" sequence 14 to 21 days after a purchase, timed to the median repurchase gap for their category.

Guardrail: frequency campaigns without relevance increase unsubscribes. Segment by category before sending.

## At-Risk
Who they are: previously good customers who have not bought in a while.

Actions:
- Win-back sequence: a reminder of what they bought, then a time-boxed incentive, then a final low-pressure check-in. Two or three touches, then stop.
- Ask why. A one-question survey in the win-back email produces more usable signal than the discount response rate.
- Suppress from prospecting campaigns so paid budget is not spent reaching customers you already own.

Guardrail: discount depth should be capped at the margin recovered by a single repeat order.

## Hibernating and Needs Attention
- Hibernating: low-value, long-lapsed customers. Move to a low-cost quarterly newsletter and stop paid retargeting.
- Needs Attention: a mixed group that does not fit the rules above. Review their order history before assigning an action, and refine the `CASE WHEN` thresholds if the group stays large.

## Measuring the playbook
- Track 90-day repurchase rate for each tier before and after the campaign, not open or click rate.
- Compare cohort retention at Month 1 to Month 3 on `vw_cohort_retention` for the months a campaign ran.
- A tier action is working when customers move up a tier, so report tier migration, not just revenue in the campaign month.
