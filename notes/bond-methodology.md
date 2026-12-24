# Reading the four figures

A donor is diversified if its bonds are redeemed by more than one distinct political party. The donor portfolio is assembled over the observed purchase dates. Donation values are nominal INR.

1. **Expenditure quartiles.** Rank donors by cumulative expenditure and divide the sample into four equal groups of 214. Report the share in each group with at least two recipient parties. Ties in expenditure at the quartile boundaries are split; the stored table preserves the original sorting convention.
2. **Contemporaneous diversification.** Count distinct donors ever contributing to multiple parties within the same purchase date, month, year or the entire observation period. The BJP/INC count is a subset of the multiple-party count. Purchase dates are not dates of delivery to the party.
3. **Concentration.** Compare the number share of multi-party donors with the value share of all their observed donations, irrespective of how much they contributed to each party. This is not the share of money specifically diverted from a primary party.
4. **Transaction opportunity.** Group donors by number of bonds purchased. At least two are needed to finance more than one party. The rise in diversification can therefore partly be mechanical.

Portfolio concentration is measured by the Herfindahl-Hirschman index: sum of squared political-party expenditure shares. It equals one when all contributions go to one party.

## The exploratory turnover comparison

For candidate clean governing-party changes, compare the same donors in six- and twelve-month windows around the election result month (excluded). A donor must have a purchase at an issuing bank branch within the state in both windows. This is a very restrictive proxy: issuing-branch location does not determine company or campaign geography. The observed bond series ends in January 2024; windows extending beyond the data are excluded. Only a handful of repeat donors survive and the results are too sparse to support inference. The event files document those exclusions and results, rather than conceal them.

## Source

Dataful dataset 19700 is matched from the ECI/SBI disclosures. The raw archive has 20,551 records: 16,519 paid organizational records, 2,222 paid individuals, 87 expired organizations, 43 expired individuals, and 1,680 with missing organization/type or linkage fields. The analysis uses only the paid matched organizational sample. Standardized purchaser names are source-defined and have not been resolved to CINs. Organizations need not be incorporated firms.
