//
//  MapPinEditorView.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI
import MapKit
import CoreLocation

struct MapPinEditorView: View {
    let initialCoordinate: CLLocationCoordinate2D
    let initialAddress: String?
    let onConfirm: (CLLocationCoordinate2D) -> Void

    @State private var pinCoordinate: CLLocationCoordinate2D
    @State private var cameraPosition: MapCameraPosition
    @State private var isDraggingPin = false
    @State private var address: String?
    @State private var geocodeTask: Task<Void, Never>?

    @Environment(\.dismiss) private var dismiss

    init(
        coordinate: CLLocationCoordinate2D,
        address: String?,
        onConfirm: @escaping (CLLocationCoordinate2D) -> Void
    ) {
        self.initialCoordinate = coordinate
        self.initialAddress = address
        self.onConfirm = onConfirm
        _pinCoordinate = State(initialValue: coordinate)
        _cameraPosition = State(initialValue: .region(MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        )))
        _address = State(initialValue: address)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Harita — tam ekran, serbestçe gezebilir
                MapReader { proxy in
                    Map(position: $cameraPosition) {
                        // Pin sadece görsel, sürükleme gesture ile taşınıyor
                        Annotation("", coordinate: pinCoordinate) {
                            pinView
                        }
                    }
                    .ignoresSafeArea(edges: .bottom)
                    // Haritaya tek dokunuş → pin oraya taşın
                    .onTapGesture { screenPoint in
                        if let coord = proxy.convert(screenPoint, from: .local) {
                            movePinTo(coord)
                        }
                    }
                }

                // Orta crosshair ipucu (opsiyonel — kullanıcıya "buraya taşı" hissi verir)
                VStack {
                    Spacer()
                    // Alt bilgi kartı
                    infoCard
                }
            }
            .navigationTitle(String(localized: "map.editor_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(AppColors.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "action.cancel")) {
                        dismiss()
                    }
                    .foregroundColor(AppColors.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "map.apply")) {
                        onConfirm(pinCoordinate)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.accent)
                }
            }
        }
    }

    // MARK: - Pin View (sürüklenebilir)
    private var pinView: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(isDraggingPin ? AppColors.accent.opacity(0.3) : .clear)
                    .frame(width: 56, height: 56)
                    .animation(.easeInOut(duration: 0.15), value: isDraggingPin)

                Circle()
                    .fill(AppColors.accent)
                    .frame(width: 36, height: 36)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
                    .scaleEffect(isDraggingPin ? 1.2 : 1.0)
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isDraggingPin)

                Image(systemName: "mappin")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
            }
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { _ in
                        if !isDraggingPin { isDraggingPin = true }
                    }
                    .onEnded { _ in
                        isDraggingPin = false
                    }
            )

            Ellipse()
                .fill(.black.opacity(0.2))
                .frame(width: 14, height: 5)
                .offset(y: -3)
        }
    }

    // MARK: - Alt Bilgi Kartı
    private var infoCard: some View {
        VStack(spacing: 12) {
            // Adres
            HStack(spacing: 10) {
                Image(systemName: "location.fill")
                    .foregroundColor(AppColors.accent)
                    .font(.subheadline)

                Text(address ?? String(localized: "map.selecting_location"))
                    .font(.subheadline)
                    .foregroundColor(address != nil ? AppColors.textPrimary : AppColors.textSecondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Koordinat
            HStack {
                Label(
                    String(format: "%.6f, %.6f", pinCoordinate.latitude, pinCoordinate.longitude),
                    systemImage: "arrow.triangle.2.circlepath"
                )
                .font(.caption)
                .foregroundColor(AppColors.textSecondary)
                Spacer()
            }

            // Yardım metni
            HStack(spacing: 6) {
                Image(systemName: "hand.tap")
                    .font(.caption2)
                Text(String(localized: "map.hint"))
                    .font(.caption2)
            }
            .foregroundColor(AppColors.textSecondary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppColors.cardBackground)
                .shadow(color: .black.opacity(0.3), radius: 12, y: -4)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 32)
    }

    // MARK: - Helpers
    private func movePinTo(_ coord: CLLocationCoordinate2D) {
        pinCoordinate = coord
        // Kamerayı pin'e yumuşakça ortala
        withAnimation(.easeInOut(duration: 0.4)) {
            cameraPosition = .region(MKCoordinateRegion(
                center: coord,
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ))
        }
        reverseGeocode(coord)
    }

    private func reverseGeocode(_ coord: CLLocationCoordinate2D) {
        geocodeTask?.cancel()
        address = nil
        geocodeTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            let geocoder = CLGeocoder()
            let placemarks = try? await geocoder.reverseGeocodeLocation(
                CLLocation(latitude: coord.latitude, longitude: coord.longitude)
            )
            if let p = placemarks?.first {
                let parts = [p.subLocality, p.locality, p.administrativeArea, p.country]
                    .compactMap { $0 }
                address = parts.isEmpty ? nil : parts.joined(separator: ", ")
            }
        }
    }
}
