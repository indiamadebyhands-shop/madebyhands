// Generated from the approved "MadeByHands Terms and Conditions" (version 1.0).
// Keep the wording identical to the approved document; change facts such as
// the notice address in legal_info.dart instead of here.
import 'package:madebyhands/core/legal/legal_info.dart';

class TermsClause {
  final String number;
  final String text;
  const TermsClause(this.number, this.text);
}

class TermsSection {
  final String number;
  final String title;
  final List<TermsClause> clauses;
  const TermsSection(this.number, this.title, this.clauses);
}

/// Where the notice address / phone number go; filled in (or left out) by
/// [resolveTermsText].
const _addressToken = '{address}';
const _phoneToken = '{phone}';

/// Who runs MadeByHands: clause 1.1 of the terms and the opening of both
/// privacy policies. Show it through [resolveTermsText].
const whoWeAre =
    'MadeByHands ("we", "us", or "our") is a handmade goods marketplace '
    'operated by Payal Majumdar and Reshob Roychoudhury as individuals in '
    'India. We are not yet registered as a business entity but intend to '
    'complete registration as we grow.$_addressToken';

/// Replaces the address and phone placeholders. When a detail has not been
/// set yet, the sentence or line that would quote it is dropped.
String resolveTermsText(
  String text, {
  String address = noticeAddress,
  String phone = grievanceOfficerPhone,
}) {
  final addressSentence = address.trim().isEmpty
      ? ''
      : ' Our address for notices is ${address.trim()}, India.';
  var result = text.replaceAll(_addressToken, addressSentence);
  result = phone.trim().isEmpty
      ? result.replaceAll('\nPhone: $_phoneToken', '')
      : result.replaceAll(_phoneToken, phone.trim());
  return result;
}

const termsSections = <TermsSection>[
  TermsSection('1', 'Who we are', [
    TermsClause('1.1', whoWeAre),
    TermsClause('1.2', 'Our website is madebyhands.shop. Our app is MadeByHands on Google Play.'),
    TermsClause('1.3', 'For general help and complaints, write to $legalContactEmail.'),
    TermsClause('1.4', 'By creating an account, or by buying or selling on MadeByHands, you agree to these terms and to our Privacy Policy. If you do not agree, do not use the app.'),
  ]),
  TermsSection('2', 'What MadeByHands is, and what it is not', [
    TermsClause('2.1', 'MadeByHands is an online marketplace. It is a technology platform that lets independent creators list and sell handmade products to buyers in India.'),
    TermsClause('2.2', 'We are an intermediary. We do not make, own, pack or inspect the products, and we never take title to them.'),
    TermsClause('2.3', 'The contract of sale is between the buyer and the creator. The creator is the seller of record and is responsible for the product, its quality, its description, and the taxes on the sale.'),
    TermsClause('2.4', 'We provide the storefront, listing pages, cart, checkout, payment collection, order tracking, reviews and support.'),
    TermsClause('2.5', 'We are not a party to the sale contract. We do not guarantee that a listing is accurate or that a creator will perform. Where something goes wrong, we step in and decide on the money we hold (section 15).'),
    TermsClause('2.6', 'We collect the buyer\'s payment on the creator\'s behalf and hold it until the order is delivered, then pay the creator (section 11).'),
  ]),
  TermsSection('3', 'Eligibility and your account', [
    TermsClause('3.1', 'You must be 18 or older and able to contract under Indian law. If you are under 18 you may not hold an account, because a minor\'s contract is void in India.'),
    TermsClause('3.2', 'One person may hold one buyer account and one creator account, on the same email address. Accounts are personal, not transferable and not for sale.'),
    TermsClause('3.3', 'You sign in with your Google account. Keep that account secure. Anything done through your signed-in MadeByHands account is treated as done by you.'),
    TermsClause('3.4', 'Give true details: your name, phone number, delivery addresses, and if you sell, the details in section 4.'),
    TermsClause('3.5', 'Tell us at $legalContactEmail immediately if someone else uses your account, or if you see an order you did not place.'),
    TermsClause('3.6', 'We may ask you to verify your phone, email or identity before you sell or receive a payout.'),
  ]),
  TermsSection('4', 'Creators: what you promise', [
    TermsClause('4.1', 'Sell only goods you made yourself, by hand, or with minimal tool assistance. Nothing mass-produced, factory-made, resold or dropshipped.'),
    TermsClause('4.2', 'Be honest about handmade. Describe the materials, the process and the time taken. If a part is machine-finished or bought in (beads, fittings, frames), say so in the listing.'),
    TermsClause('4.3', 'Listings must be accurate: real photos of the item or an identical item, true measurements, materials, colour, finish, care instructions, and a realistic making and dispatch time. No borrowed photos, no stock images, no "similar to" photos.'),
    TermsClause('4.4', 'Show the full price in one figure: the item price and any delivery charge. No charge may appear for the first time at checkout.'),
    TermsClause('4.5', 'Keep stock correct. If you cannot fulfil an order, take the listing off or reduce the quantity before another order is placed, or cancel the order, and tell the buyer and us within 24 hours.'),
    TermsClause('4.6', 'Pack safely for transit, ship only to the address on the order, add tracking where the app allows, and mark an order shipped only when you have actually shipped it.'),
    TermsClause('4.7', 'Where the Legal Metrology (Packaged Commodities) Rules, 2011 apply, the listing and the package must carry the required declarations: maker\'s name and address, common name of the product, net quantity, and MRP inclusive of all taxes.'),
    TermsClause('4.8', 'Sell only goods that are legal to sell in India. Section 14 lists what is not allowed.'),
    TermsClause('4.9', 'You must accept a contract with us before you list. For a marketplace seller that is a legal requirement, and this document plus the creator onboarding form is that contract.'),
    TermsClause('4.10', 'You keep ownership of your designs and your photographs. You give us the licence in section 13.'),
  ]),
  TermsSection('5', 'Buyers: what you promise', [
    TermsClause('5.1', 'Give a correct delivery address and a phone number you answer. We and the creator rely on them.'),
    TermsClause('5.2', 'Pay the total shown at checkout. All prices are in Indian rupees.'),
    TermsClause('5.3', 'Read the listing. Handmade items vary. Small differences in colour, grain, size and finish are normal and are part of the product, not a defect, unless the listing promised otherwise.'),
    TermsClause('5.4', 'Do not use a creator\'s photos or designs to make and sell copies.'),
    TermsClause('5.5', 'Do not place fake orders, refuse deliveries without reason, or abuse returns.'),
    TermsClause('5.6', 'Check the parcel when it arrives and report damage or a wrong item within 24 hours (section 10).'),
  ]),
  TermsSection('6', 'Orders and pricing', [
    TermsClause('6.1', 'An order is your offer to the creator. The creator must accept it within 24 hours. You can follow the status in My Orders.'),
    TermsClause('6.2', 'The statuses you will see are: placed, confirmed, shipped, delivered, cancelled, and refunded where the creator declines the order.'),
    TermsClause('6.3', 'A cart can hold items from more than one creator. Each creator\'s items become a separate order, with separate shipping, tracking and returns. Checkout shows this before you pay.'),
    TermsClause('6.4', 'Creators set their own prices, including delivery charges. The total you pay is the creator\'s charge plus the platform fee, and it is shown before you pay. Nothing is added afterwards.'),
    TermsClause('6.5', 'If a price is obviously wrong (a typo, a misplaced decimal), we may cancel the order and refund you in full before it ships.'),
    TermsClause('6.6', 'We may limit quantities or refuse an order where we suspect fraud, resale abuse or a pricing error.'),
    TermsClause('6.7', 'We record your activity on MadeByHands: the items you add to your cart, the items you remove, and the items you leave in your cart without completing the order, along with your browsing, search and wishlist activity. We use these records to show your cart, to remind you about items you left behind, to understand what is and is not selling, and to keep the platform working properly. Our Privacy Policy explains this in more detail.'),
  ]),
  TermsSection('7', 'Commissions and custom orders', [
    TermsClause('7.1', 'Where a buyer commissions a piece or asks for it to be customised, the buyer is paying for the physical work and its delivery. Copyright and all intellectual property in the design remain with the creator unless the creator agrees in writing to transfer or license them.'),
    TermsClause('7.2', 'The buyer may keep, gift or resell the physical piece. The buyer may not reproduce it commercially, mass-produce it, or use the design on merchandise without the creator\'s written permission.'),
    TermsClause('7.3', 'The creator may photograph the work and display it in their portfolio and on MadeByHands, unless the buyer objects in writing before the order is accepted.'),
  ]),
  TermsSection('8', 'Platform fee and payments', [
    TermsClause('8.1', 'A platform fee applies to each creator order, and a commission may apply on higher-value orders. The amount you pay is shown at checkout before payment, and any commission is shown in the creator\'s payout statement.'),
    TermsClause('8.2', 'Payment is collected through Razorpay. We do not store your card number, CVV, UPI PIN or netbanking password; Razorpay handles those.'),
    TermsClause('8.3', 'We never ask for your OTP, UPI PIN or card details over chat, email or phone. Anyone who does is not us.'),
    TermsClause('8.4', 'Your bank or Razorpay may charge a fee for a failed payment. That is between you and them.'),
    TermsClause('8.5', 'The money you pay is held by us on the creator\'s behalf until the order is delivered. That is what lets us refund you without chasing the creator.'),
    TermsClause('8.6', 'For creators, the platform fee is added to the buyer\'s total at checkout and is not deducted from your amount. The buyer sees your price (item plus delivery) with the fee on top of it. Section 11 covers what we pay you.'),
  ]),
  TermsSection('9', 'Shipping and delivery', [
    TermsClause('9.1', 'The creator ships using the courier shown in the app. Delivery estimates are estimates and are the creator\'s responsibility, not promises.'),
    TermsClause('9.2', 'Risk in the goods passes to you when they are delivered to the address you gave.'),
    TermsClause('9.3', 'If delivery fails because the address was wrong or nobody was reachable, the parcel may come back and the order may be treated under section 10.'),
    TermsClause('9.4', 'If the app shows Delivered and you did not receive it, tell us within 48 hours and we will investigate with the courier.'),
  ]),
  TermsSection('10', 'Cancellations, returns and refunds', [
    TermsClause('10.1', 'There is no cancel button in the app. If you want to cancel an order before it is dispatched, write to $legalContactEmail with the order ID, and we will ask the creator to stop it. Once the order has been dispatched it cannot be cancelled.'),
    TermsClause('10.2', 'We may cancel an order if the creator cannot fulfil it, the item is out of stock, or we suspect fraud. You get a full refund, including the platform fee.'),
    TermsClause('10.3', 'We do not accept returns as a general policy. We consider a return case by case only where the item arrived damaged, defective or broken in transit, a different item arrived, or the item is materially different from the listing. Nothing here takes away your right under the Consumer Protection Act, 2019 to reject goods that are defective or not as described.'),
    TermsClause('10.4', 'To raise one of these cases, tell us within 24 hours of delivery, send photos of the item and the packaging, and keep the packaging until the claim is closed.'),
    TermsClause('10.5', 'Items damaged after delivery are not returnable.'),
    TermsClause('10.6', 'Refunds go back to the original payment method through Razorpay, within 5 to 7 working days of approval. Your bank may take longer to show it.'),
    TermsClause('10.7', 'The platform fee is refunded if the order is cancelled before it is dispatched, or if we cancel it.'),
    TermsClause('10.8', 'The creator pays return shipping where the item was damaged, defective or wrong. In any other case where a return is agreed, we will tell you who pays.'),
    TermsClause('10.9', 'If a creator does not respond to a valid claim within 48 hours, we decide the claim and refund from the money we hold.'),
  ]),
  TermsSection('11', 'Creator payouts', [
    TermsClause('11.1', 'We hold the order amount until the order is delivered.'),
    TermsClause('11.2', 'We then pay you your price for the order, less any commission that applies, to the bank account or UPI ID you registered.'),
    TermsClause('11.3', 'Payouts run 3 working days after delivery. Bank holidays and Razorpay settlement time can add a day or two.'),
    TermsClause('11.4', 'We may hold a payout while a return, dispute, chargeback or fraud check is open, and release it or refund the buyer when that closes.'),
    TermsClause('11.5', 'You need a PAN on file before your first payout. KYC is done through Razorpay.'),
    TermsClause('11.6', 'If money goes to the wrong account because of details you gave us, that is your loss. Check your bank details in Account settings.'),
  ]),
  TermsSection('12', 'Reviews, stories and other content', [
    TermsClause('12.1', 'Only a buyer who received the order can review it, once per order.'),
    TermsClause('12.2', 'Reviews must describe your own experience. No paid reviews, no review swaps, no creators reviewing their own products, no reviews from friends and family.'),
    TermsClause('12.3', 'We do not edit the substance of a review. We may remove one that breaks section 14, or that we can show is fake.'),
    TermsClause('12.4', 'Creator stories, photos and text are content. They must be your own work and true.'),
    TermsClause('12.5', 'We may use your review, story or listing photo, with your name or storefront name, to promote MadeByHands. Write to $legalContactEmail to ask us to stop.'),
    TermsClause('12.6', 'AI-generated images in a listing must be labelled, and must never be used to show a product that does not exist.'),
  ]),
  TermsSection('13', 'Intellectual property', [
    TermsClause('13.1', 'You own what you make and what you photograph. Nothing here transfers your copyright to us.'),
    TermsClause('13.2', 'You give us a free, non-exclusive, worldwide licence to store, resize, display and promote your listing photos, text and stories while they are on MadeByHands, and for our marketing. You can end it for future use by removing the listing or writing to us.'),
    TermsClause('13.3', 'We own the MadeByHands name, logo, app, code, design and the way the platform looks and works. Do not copy, reverse-engineer or resell any of it.'),
    TermsClause('13.4', 'Buying an item does not give you the right to reproduce its design commercially, or to use the creator\'s photos.'),
    TermsClause('13.5', 'If you believe content on MadeByHands infringes your copyright or trademark, write to $legalContactEmail with the listing link, what is yours, and proof that it is yours. We act under the Information Technology Act, 2000 and its takedown rules.'),
    TermsClause('13.6', 'We act on a valid takedown request within 36 hours, and within 24 hours where the content is sexual in nature or is an impersonation of a real person.'),
  ]),
  TermsSection('14', 'Prohibited conduct', [
    TermsClause('14.1', 'No illegal goods: drugs, weapons, wildlife products, ivory, counterfeit or knock-off branded goods, stolen goods, alcohol, tobacco, medicines, hazardous chemicals, or anything banned in India.'),
    TermsClause('14.2', 'No content that is obscene or pornographic, sexualises children, harasses or bullies, or is hateful on grounds of religion, caste, gender, ethnicity or sexuality, or that is defamatory or invades someone\'s privacy.'),
    TermsClause('14.3', 'No content that infringes someone\'s intellectual property, impersonates anyone, spreads deliberate misinformation, carries malware, or breaks any law.'),
    TermsClause('14.4', 'No deepfakes, and no synthetic images, audio or video of a real person without their consent.'),
    TermsClause('14.5', 'No scraping, bulk downloading, automated ordering, bots, load testing, or attempts to break, overload or bypass our systems or our payments.'),
    TermsClause('14.6', 'No manipulating reviews, ratings, orders or the ranking of listings.'),
    TermsClause('14.7', 'No using MadeByHands to send spam, or to move money that is not for a real order.'),
    TermsClause('14.8', 'No using someone else\'s account, a fake identity, or a creator profile that is not you.'),
    TermsClause('14.9', 'Breaking this section can mean a delisted listing, a suspended account, a closed account, and a report to law enforcement.'),
  ]),
  TermsSection('15', 'Complaints and disputes between users', [
    TermsClause('15.1', 'If something goes wrong with an order, raise it from My Orders or write to $legalContactEmail with the order ID.'),
    TermsClause('15.2', 'Every complaint gets a ticket number so you can track it.'),
    TermsClause('15.3', 'We first try to get the buyer and the creator to settle it between themselves. If they cannot, we decide on the evidence and act on the money we hold.'),
    TermsClause('15.4', 'Our decision about a refund from held money settles the matter on the platform. It does not take away anyone\'s right to go to a consumer commission or a court.'),
    TermsClause('15.5', 'We keep order and complaint records for as long as the law requires.'),
  ]),
  TermsSection('16', 'Our liability', [
    TermsClause('16.1', 'We run the platform. We are not the seller and we do not make the products.'),
    TermsClause('16.2', 'We are not liable for the quality, safety, legality or fitness of an item; a creator\'s failure to ship or a delay in shipping; a courier\'s delay, damage or loss; or anything a user posts.'),
    TermsClause('16.3', 'Where we are liable, our total liability for a claim is limited to the amount paid for the order that caused it.'),
    TermsClause('16.4', 'We are not liable for indirect or consequential loss, or for lost profit, goodwill or data.'),
    TermsClause('16.5', 'Nothing here limits liability that Indian law does not allow us to limit, including your rights under the Consumer Protection Act, 2019.'),
    TermsClause('16.6', 'We do not promise uninterrupted service. The app may be down for maintenance, updates, or reasons outside our control.'),
  ]),
  TermsSection('17', 'Indemnity', [
    TermsClause('17.1', 'You agree to cover us for claims, losses, penalties and reasonable legal costs that come from your breach of these terms, content you post, goods you sell, your taxes, your infringement of someone\'s rights, or your misuse of the platform.'),
    TermsClause('17.2', 'We will tell you about a claim and let you take part in defending it. We will not settle a claim in a way that admits your fault without asking you.'),
  ]),
  TermsSection('18', 'Suspension and termination', [
    TermsClause('18.1', 'You can close your account at any time from Account settings or by writing to us. Open orders and pending payouts still finish.'),
    TermsClause('18.2', 'We may delist a listing, pause payouts, or suspend or close an account if you break these terms, if we get a credible complaint, if the law or a court order requires it, or if we suspect fraud.'),
    TermsClause('18.3', 'Where we can, we tell you why and give you a chance to respond.'),
    TermsClause('18.4', 'If we close an account for a serious breach, we may keep money we hold to cover refunds, chargebacks and claims.'),
    TermsClause('18.5', 'The sections that must survive do survive: intellectual property, liability, indemnity, and governing law.'),
  ]),
  TermsSection('19', 'Changes to these terms', [
    TermsClause('19.1', 'We may change these terms as the app changes. Each version carries a new date at the top.'),
    TermsClause('19.2', 'A change that affects your money, your listings or your rights gets at least 15 days\' notice by email or in-app before it applies.'),
    TermsClause('19.3', 'If you keep using MadeByHands after a change takes effect, you accept it. If you do not accept it, stop using the app and close your account.'),
    TermsClause('19.4', 'The terms in force when you placed an order govern that order.'),
  ]),
  TermsSection('20', 'Governing law and jurisdiction', [
    TermsClause('20.1', 'These terms are governed by the laws of India.'),
    TermsClause('20.2', 'The courts at Bhubaneswar, Odisha have exclusive jurisdiction.'),
    TermsClause('20.3', 'Write to the grievance officer before going to court. Most things are settled there.'),
    TermsClause('20.4', 'Nothing here stops a consumer from complaining to the National Consumer Helpline or to a Consumer Commission under the Consumer Protection Act, 2019.'),
  ]),
  TermsSection('21', 'Grievance officer and contact', [
    TermsClause('21.1', 'Grievance Officer, for the Consumer Protection (E-Commerce) Rules, 2020 and the IT Rules, 2021:\nName: $grievanceOfficerName\nDesignation: Grievance Officer\nEmail: $grievanceOfficerEmail\nPhone: {phone}'),
    TermsClause('21.2', 'We acknowledge a consumer complaint within 48 hours and resolve it within one month.'),
    TermsClause('21.3', 'We acknowledge a content or IT grievance within 24 hours and resolve it within 7 days.'),
    TermsClause('21.4', 'If you are not satisfied with the grievance officer\'s decision, you may appeal to the Grievance Appellate Committee under the IT Rules, 2021 within 30 days.'),
    TermsClause('21.5', 'Other contacts: support, payments and legal notices all go to $legalContactEmail.'),
  ]),
  TermsSection('22', 'General', [
    TermsClause('22.1', 'These terms, the Privacy Policy and the creator onboarding form are the whole agreement between us.'),
    TermsClause('22.2', 'If one clause cannot be enforced, the rest still apply.'),
    TermsClause('22.3', 'You may not transfer your rights under these terms. We may transfer ours to a successor.'),
    TermsClause('22.4', 'A notice to you goes to the email on your Google account or as an in-app notification. A notice to us goes to the grievance officer\'s email.'),
    TermsClause('22.5', 'If we do not act on a breach straight away, we can still act on it later.'),
    TermsClause('22.6', 'These terms are in English. If we translate them, the English version governs.'),
  ]),
];
