# Two pre-launches, then normal sales

**New advice:** the store team now recommends Kickstarter for pre-launch 1 (`RISKS.md`). The owner decides once a sample passes. This page is the plan for selling from our own store.

Sell part of shipment 1 and part of shipment 2 before they land. The money helps pay for the next shipment. After that, sell only what is in stock.

Figures come from `node tools/year-plan.js`. They are a best case at a $14 factory price that no supplier has confirmed.

## How it runs
| | Pre-launch 1 | Pre-launch 2 | After that |
|---|---|---|---|
| Opens | When shipment 1 leaves the factory | When shipment 2 leaves the factory | Shipment 2 is in the warehouse |
| Price, one set / two sets | $79 / $139 | $79 / $139 | $89 / $159 |
| Most you may sell | 175 of 285 sets | 200 sets | What is in stock |
| Best-case orders | 90 | 150 | Growing each month |
| Money taken | $8,730 | $14,550 | |
| Helps pay for | Shipment 2 | Shipment 3 | |

You still pay for shipment 1 yourself, about $8,800 with samples and setup. The pre-launches take the pressure off after that.

**How many orders pay for the next 300 sets ($7,782)?** About 132 at pre-launch prices with influencers and some ads, or 106 if they all come from free videos. Both fit under the 175-set limit. The best case of 90 orders pays for about two-thirds of it.

## Cash in hand, best case
End of month. Month 0 is the month pre-launch 1 runs.

| Month | No pre-launch | Two pre-launches |
|---|---|---|
| 0 | $35 | $3,567 |
| 1 | $2,760 | $3,258 |
| 2 | $2,930 | $8,475 |
| 3 | $1,298 | $7,427 |
| 4 | $1,737 | $7,866 |
| 5 | $3,556 | $9,685 |
| 6 | $5,485 | $11,614 |

Year profit is about $340,000 with them and $334,000 without. Their job is cash, not extra profit. The model holds back a quarter of pre-launch money until orders ship, because payment companies sometimes do that.

## Rules that protect you
1. **No sample, no pre-launch.** Open only after a sample passes `SUPPLIERS.md`, with real photos on the page.
2. **Shipment 1 is paid for and has left the factory first.** Then a late or short pre-launch cannot stop it.
3. **Promise a late date.** Take the forwarder's arrival date and add three weeks for customs and Amazon check-in.
4. **Keep a quarter of the money untouched** until those orders ship. It covers refunds.
5. **Pre-orders ship before anyone else.** The page promises this.
6. **Never open pre-launch 2 while pre-launch 1 orders are still waiting.**

## The law on ship dates
From Federal Trade Commission guidance. The pages were read through search summaries, so read the [business guide](https://www.ftc.gov/business-guidance/resources/business-guide-ftcs-mail-internet-or-telephone-order-merchandise-rule) before opening.
- You need a reasonable basis for the ship date you show. With no date, you must ship within 30 days.
- If you will miss it, tell buyers before the date and let them cancel for a refund.
- For a delay of 30 days or less, silence can count as a yes if your email says so.
- For a longer or unknown delay, you need a clear yes. Without one, cancel and refund.

`site-premium/policies.html` already says this.

## Set it up in Wix
- Turn on [pre-order](https://support.wix.com/en/article/wix-stores-allowing-customers-to-pre-order-products) for both products. Track exact stock and set the limit, so sales stop by themselves. A two-set order uses two sets.
- Put the ship date in the pre-order message.
- Wix charges the full price at checkout. It cannot take a deposit.
- With Wix Payments, pre-orders must arrive within 12 months and cannot be crowdfunding. This plan sells stock that is already made.
- Before opening, ask Wix support whether they will hold any pre-order money, and for how long.
- Amazon will not ship these until stock is checked in. Send the orders to it that day.

In `site-premium/config.js`, fill in `shipBy` and both `preorderUrl` links. The button stays closed until then. For pre-launch 2, change `round` to 2, `sets` to 200 and the date. When both are done, set `on` to false and rewrite the "When can I order?" answer in `index.html`, in both places.

## Timeline for each round
| When | Do |
|---|---|
| 3 weeks before | Post the pack-with-me and second-zipper videos. Point to an email list. Creators get their sets now, so they have time to film (`CREATORS.md`) |
| Day 1 | Email the list first, then post |
| Days 2 to 13 | One video a day. Answer every comment |
| Day 14, or sold out | Close. Order the next shipment |

## Go or stop, on day 14
| Pre-launch 1 orders | Do this |
|---|---|
| 90 or more | Order at least 300 more sets and plan pre-launch 2 |
| 40 to 89 | Reorder 300 when about 130 sets are left. Pre-launch 2 can be smaller |
| 20 to 39 | Sell shipment 1 first. Do not reorder yet |
| Under 20 | Stop spending. Change the videos or the price before anything else |

## Emails
**Waitlist opens.** Subject: You are first in line
> Tuckset pre-orders open on ___. You get in a day before everyone else, at $79 instead of $89. There are 175 sets in this round.

**Order received.** Subject: Your Tuckset pre-order is in
> Thank you. Your set ships by ___. We will email you when it reaches the US and again with tracking. Changed your mind? Reply before it ships and we will refund you in full.

**Stock has landed.** Subject: Your set is in the country
> The shipment arrived. Pre-orders go out first, and tracking is next.

**Late by 30 days or less.** Subject: New ship date for your Tuckset order
> We will miss the date we gave you. Your set will now ship by ___. If you are happy to wait, you do not need to do anything, and we will take that as a yes. To cancel for a full refund, reply "refund."

**Later than that, or no date.** Subject: Keep your order or get a refund?
> Your set is delayed until ___. Reply "keep" to wait. If we do not hear from you by ___, we will cancel the order and refund you in full.
