// Mein Leben – Stundenraster des Kalenders: ein Tag, auf iPad und Mac auch die ganze Woche nebeneinander.

import LifeConnect
import LifeDesign
import LifeTime
import SwiftUI

struct StundenAnsicht: View {
    let tage: [Date]
    let jetzt: Date
    let jeTag: [Date: [Kalendereintrag]]
    let laender: [Bundesland]
    let zeit: Zeitangaben
    @Environment(\.dynamicTypeSize) private var schrift
    @ScaledMetric private var stunde: CGFloat = 56
    private let streifen: CGFloat = 180
    @ScaledMetric(relativeTo: .caption) private var rand: CGFloat = 48

    var body: some View {
        VStack(spacing: 0) {
            // Viel Ganztägiges bekommt einen eigenen, rollbaren Streifen, damit das Stundenraster sichtbar bleibt.
            if schrift.isAccessibilitySize || tage.contains(where: { tag in (jeTag[tag] ?? []).count(where: \.ganztaegig) > 3 }) {
                ScrollView { kopf }.frame(height: streifen)
            } else {
                kopf
            }
            Divider()
            ScrollViewReader { rolle in
                ScrollView {
                    ZStack(alignment: .topLeading) {
                        linien
                        HStack(alignment: .top, spacing: 2) {
                            ForEach(tage, id: \.self) { spalte($0) }
                        }
                        .padding(.leading, rand)
                    }
                    .padding(.vertical, 8)
                }
                .onAppear { rolle.scrollTo(ersteStunde, anchor: .top) }
            }
        }
    }

    /// Beginnt bei 7 Uhr, früher, wenn vorher schon etwas ansteht.
    private var ersteStunde: Int {
        let fruehe = tage.flatMap { tag in zeitliche(tag).filter { $0.beginn >= tag }.map { zeit.kalender.component(.hour, from: $0.beginn) } }
        return min(7, fruehe.min() ?? 7)
    }

    private func zeitliche(_ tag: Date) -> [Kalendereintrag] { (jeTag[tag] ?? []).filter { !$0.ganztaegig } }

    // MARK: - Ganztägiges

    @ViewBuilder
    private var kopf: some View {
        if tage.count == 1, let tag = tage.first {
            let ganztags = (jeTag[tag] ?? []).filter(\.ganztaegig)
            if !ganztags.isEmpty {
                VStack(spacing: 0) {
                    ForEach(ganztags) { EintragZeile(eintrag: $0, tag: tag, laender: laender, zeit: zeit) }
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
                .padding(.bottom, 4)
            }
        } else {
            HStack(alignment: .top, spacing: 2) {
                ForEach(tage, id: \.self) { tag in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(zeit.wochentagKurz(tag)) \(zeit.datumKurz(tag))")
                            .font(.subheadline.weight(zeit.kalender.isDate(tag, inSameDayAs: jetzt) ? .bold : .regular))
                            .foregroundStyle(zeit.kalender.isDate(tag, inSameDayAs: jetzt) ? LifeTheme.meinLeben.farbe : .primary)
                            .accessibilityLabel("\(zeit.wochentag(tag)), \(zeit.datumLang(tag))")
                        ForEach((jeTag[tag] ?? []).filter(\.ganztaegig)) { eintrag in
                            EintragSprung(eintrag: eintrag) {
                                Text(eintrag.titel)
                                    .font(.caption)
                                    .foregroundStyle(Color.primary)
                                    .lineLimit(2)
                                    .padding(4)
                                    .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
                                    .background(eintrag.farbe(laender).opacity(0.2), in: .rect(cornerRadius: 4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(eintrag.titel), \(eintrag.herkunft)")
                            .accessibilityIdentifier("eintrag-\(eintrag.titel)")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
            .padding(.leading, rand)
            .padding(.bottom, 4)
        }
    }

    // MARK: - Raster

    private var linien: some View {
        VStack(spacing: 0) {
            ForEach(0..<24, id: \.self) { nummer in
                HStack(alignment: .top, spacing: 4) {
                    Text(String(format: "%02d:00", nummer))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(width: rand - 4, alignment: .trailing)
                    VStack { Divider() }
                }
                .frame(height: stunde, alignment: .top)
                .id(nummer)
            }
        }
        .accessibilityHidden(true)
    }

    private func spalte(_ tag: Date) -> some View {
        let eintraege = zeitliche(tag)
        let lagen = eintraege.map { lage($0, am: tag) }
        // Nebeneinander stehen auch Termine, die nur durch die Mindesthöhe aneinanderstoßen.
        let plaetze = Kalenderraster.spalten(lagen.map { (tag.addingTimeInterval($0.von * 3600), tag.addingTimeInterval($0.bis * 3600)) })
        return GeometryReader { flaeche in
            ZStack(alignment: .topLeading) {
                if zeit.kalender.isDateInWeekend(tag) { Color.secondary.opacity(0.07) }
                ForEach(Array(eintraege.enumerated()), id: \.element.id) { i, eintrag in
                    let breite = flaeche.size.width / CGFloat(plaetze[i].spalten)
                    block(eintrag, am: tag)
                        .frame(width: max(0, breite - 2), height: (lagen[i].bis - lagen[i].von) * stunde - 2)
                        .offset(x: breite * CGFloat(plaetze[i].spalte), y: lagen[i].von * stunde)
                }
                if zeit.kalender.isDate(tag, inSameDayAs: jetzt) {
                    TimelineView(.everyMinute) { uhr in
                        Rectangle().fill(.red).frame(height: 2).offset(y: stunden(uhr.date) * stunde)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
        }
        .frame(height: stunde * 24)
    }

    /// Nach der Uhr gerechnet, damit es auch am Tag der Zeitumstellung stimmt.
    private func stunden(_ datum: Date) -> Double {
        let t = zeit.kalender.dateComponents([.hour, .minute], from: datum)
        return Double(t.hour ?? 0) + Double(t.minute ?? 0) / 60
    }

    /// Anfang und Ende in Stunden des Tages, mindestens 30 Minuten hoch.
    private func lage(_ eintrag: Kalendereintrag, am tag: Date) -> (von: Double, bis: Double) {
        let danach = zeit.kalender.date(byAdding: .day, value: 1, to: tag) ?? tag
        let von = eintrag.beginn < tag ? 0 : min(stunden(eintrag.beginn), 23.5)
        let bis = eintrag.ende >= danach ? 24 : stunden(eintrag.ende)
        return (von, max(bis, von + 0.5))
    }

    private func block(_ eintrag: Kalendereintrag, am tag: Date) -> some View {
        EintragSprung(eintrag: eintrag) {
            HStack(alignment: .top, spacing: 4) {
                Rectangle().fill(eintrag.farbe(laender)).frame(width: 3)
                VStack(alignment: .leading, spacing: 0) {
                    Text(eintrag.titel).font(.caption.weight(.semibold))
                    Text(eintrag.zeitText(am: tag, zeit: zeit)).font(.caption2)
                }
                .foregroundStyle(Color.primary)
                .padding(.vertical, 2)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(eintrag.farbe(laender).opacity(0.2))
            .clipShape(.rect(cornerRadius: 4))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(eintrag.titel), \(eintrag.zeitText(am: tag, zeit: zeit)), \(eintrag.herkunft)")
        .accessibilityIdentifier("eintrag-\(eintrag.titel)")
    }
}
