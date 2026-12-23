# 0002. Hold the tax engine until four rules are written down

Date: 2026-12-23

## Decision

T1 to T6 may proceed. T7, T8 and T9 wait until the plan records these rules:

1. **Mixed and specific duty.** Some lines charge a percentage or a dollar amount per unit, whichever is higher. Rice, sugar, worn clothing and several June 2026 Uganda measures work this way. The calculator needs quantity, unit and URA’s monthly dollar rate. If quantity is missing, ask or refer.
2. **VAT base.** URA examples charge VAT on customs value plus duty. VAT Act section 23 also adds excise and any other fiscal charge other than VAT. Confirm current URA practice before freezing a worked total such as UGX 5,600,000.
3. **Levy exemptions.** Infrastructure levy and the import declaration fee are waived for Fifth Schedule goods, plant and machinery in chapters 84 and 85, and special operating frameworks. From 1 July 2026 they are also waived for medicines, vaccines, medical supplies and listed agrochemicals.
4. **Withholding tax.** 6% of customs value is the default, with exemptions. It is a credit against income tax. Show it separately from the cash charges.

Also flag incomplete VAT when excise may apply, and keep manufacturer duty remissions out of the calculated CET rate.

## Why

A correct tariff code with the wrong tax figure is still a wrong answer. These rules change T8 and T9, and they do not block the skeleton, database or model client.
