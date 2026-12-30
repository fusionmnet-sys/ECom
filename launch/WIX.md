# Wix setup

The store team now leans to Shopify, and neither is needed before there are real photos (`STORE.md`). This page is for the first $39 store, if you choose Wix.

## Product
| Field | Enter |
|---|---|
| Name | Tuckset compression packing cubes, set of 6 |
| Price | 39 |
| SKU | TUCK-6 (must match Amazon) |
| Track inventory | Yes, 0 until stock arrives |
| Weight | From the supplier |

Second product: **Tuckset compression packing cubes, two sets of 6**, price 69, SKU TUCK-12. Prepare this as its own item in Amazon, or confirm in the fulfillment app that two TUCK-6 units will be sent.

**Description**

> Six packing cubes with a second zipper that presses your clothes flat. Fill a cube, close the main zipper, then run the second zipper around to push the air out.
>
> In the set: two large, two medium, two small.
>
> They save space, not weight. Roll knits and T-shirts, and leave dress shirts uncompressed to limit creases.

Add the exact sizes, material and care instructions from the supplier.

## Home page, top to bottom
Copy the words from `site/index.html`. Section order: headline and suitcase, second zipper demo, three moves, what is in the set, buy box, questions.

| Style | Setting |
|---|---|
| Font | Outfit, extra bold for headings |
| Yellow | #FFC531 |
| Blue | #2447D8 |
| Dark | #15193A |
| Pale blue | #E9EEFC |

## Settings
- Shipping: United States only, free.
- Policies: copy from `site/policies.html`. Read them first, because they are promises you make to customers.
- Payments: connect in Wix with your own ID and bank details.
- Search title: Tuckset: compression packing cubes for carry-on trips
- Search description: A set of six compression packing cubes. Fill, zip, then close the second zipper to press clothes flat. Free US shipping.

## Keeping the current site instead
Create two payment links, paste them into `site/config.js`, and the buy buttons turn on. Wix's Amazon app will not send those orders by itself.
