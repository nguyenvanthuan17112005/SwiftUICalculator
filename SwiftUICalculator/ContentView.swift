//
//  ContentView.swift
//  SwiftUICalculator
//
//  Created by Nguyễn Văn Thuận on 6/12/25.
//  Updated by ChatGPT assistant on 2025-12-06.
//

import SwiftUI

struct ContentView: View {
    // Layout của bàn phím (đã đổi ô trống thành "×n")
    let grid = [
        ["AC", "⌦", "%", "/"],
        ["7", "8", "9", "X"],
        ["4", "5", "6", "-"],
        ["1", "2", "3", "+"],
        [".", "0", "×n", "="]
    ]
    
    // Các operator chính (dùng để kiểm tra hợp lệ ở cuối biểu thức)
    let operators = ["/", "+", "X", "%"]
    
    // State cho hiển thị
    @State private var visiableWorking: String = ""
    @State private var visiableResult: String = ""
    @State private var showAlert: Bool = false
    @State private var showingMultiplierSheet: Bool = false
    @State private var multiplierInput: String = "2"
    
    var body: some View {
        VStack(spacing: 0) {
        
            HStack {
                Spacer()
                Text(visiableWorking)
                    .lineLimit(1)
                    .padding()
                    .foregroundColor(.white)
                    .font(.system(size: 30, weight: .heavy))
            }
            .frame(maxWidth: .infinity, minHeight: 80)
            
      
            HStack {
                Spacer()
                Text(visiableResult)
                    .lineLimit(1)
                    .padding()
                    .foregroundColor(.white)
                    .font(.system(size: 50, weight: .heavy))
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            
            ForEach(grid, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(row, id: \.self) { cell in
                        Button(action: { buttonPressed(cell: cell) }) {
                            Text(cell)
                                .frame(maxWidth: .infinity, maxHeight: 80)
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(buttonColor(cell))
                                .background(Color.black)
                                .border(Color(.systemGray4), width: 0.5)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .alert(isPresented: $showAlert) {
            Alert(
                title: Text("Invalid Input"),
                message: Text(visiableWorking.isEmpty ? "Empty expression" : visiableWorking),
                dismissButton: .default(Text("Okay"))
            )
        }
       
        .sheet(isPresented: $showingMultiplierSheet) {
            VStack(spacing: 16) {
                Text("Multiply last number by")
                    .font(.headline)
                TextField("Multiplier", text: $multiplierInput)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)
                HStack(spacing: 20) {
                    Button("Cancel") {
                        showingMultiplierSheet = false
                    }
                    .keyboardShortcut(.cancelAction)
                    Button("OK") {
                        let ok = multiplyLastNumber(by: multiplierInput)
                        if !ok {
                            showAlert = true
                        }
                        showingMultiplierSheet = false
                    }
                    .keyboardShortcut(.defaultAction)
                }
                .padding()
            }
            .padding()
        }
    }
    
   
    func buttonColor(_ cell: String) -> Color {
        if cell == "AC" || cell == "⌦" { return .red }
        if cell == "-" || cell == "=" || operators.contains(cell) || cell == "×n" { return .orange }
        return .white
    }
    
    
    func buttonPressed(cell: String) {
        switch cell {
        case "AC":
            visiableWorking = ""
            visiableResult = ""
        case "⌦":
            if !visiableWorking.isEmpty {
                visiableWorking = String(visiableWorking.dropLast())
            }
        case "=":
            if let result = calculateResult() {
                visiableResult = result
                
            } else {
                showAlert = true
            }
        case "-":
            addMinus()
        case "X", "/", "%", "+":
            addOperator(cell)
        case "×n":
           
            showingMultiplierSheet = true
        default:
           
            if cell == "." {
                // không cho phép 2 dấu chấm liên tiếp
                if let last = visiableWorking.last, last == "." { return }
               
            }
            visiableWorking += cell
        }
    }

    func addOperator(_ cell: String) {
        guard !visiableWorking.isEmpty else { return }
        let last = String(visiableWorking.last!)
       
        if operators.contains(last) || last == "-" || last == "%" {
            visiableWorking.removeLast()
        }
        visiableWorking += cell
    }
    
    func addMinus() {
        
        if visiableWorking.isEmpty || visiableWorking.last! != "-" {
            visiableWorking += "-"
        }
    }
    
    
  
    func calculateResult() -> String? {
        guard validInput() else { return nil }
        
       
        var workings = visiableWorking.replacingOccurrences(of: "X", with: "*")
        workings = workings.replacingOccurrences(of: "%", with: "*0.01")
        
        
        let expression = NSExpression(format: workings)
        if let value = expression.expressionValue(with: nil, context: nil) as? NSNumber {
            let result = value.doubleValue
            return formatResult(val: result)
        } else {
            return nil
        }
    }
    
        func validInput() -> Bool {
        if visiableWorking.isEmpty { return false }
        let last = String(visiableWorking.last!)
        // nếu ký tự cuối là 1 trong operators hoặc là dấu trừ đơn (dang dở) -> invalid
        if operators.contains(last) || last == "-" {
            return false
        }
        return true
    }
    
    /// Định dạng kết quả: bỏ .00 nếu số nguyên, else giữ 2 chữ số thập phân
    func formatResult(val: Double) -> String {
        if val.isFinite == false {
            return "Error"
        }
        if val.truncatingRemainder(dividingBy: 1) == 0 {
            return String(format: "%.0f", val)
        } else {
            return String(format: "%.2f", val)
        }
    }
    
    
    func multiplyLastNumber(by multiplierString: String) -> Bool {
        // 1. chuẩn hoá multiplier
        let cleanedMultiplier = multiplierString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let multiplier = Double(cleanedMultiplier) else {
            return false
        }
        
        // 2. regex để tìm số cuối (hỗ trợ dấu âm và thập phân)
        let pattern = "(-?\\d*\\.?\\d+)$"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return false
        }
        
        let nsString = visiableWorking as NSString
        let fullRange = NSRange(location: 0, length: nsString.length)
        let matches = regex.matches(in: visiableWorking, options: [], range: fullRange)
        guard let lastMatch = matches.last else { return false }
        let matchRange = lastMatch.range(at: 1).length > 0 ? lastMatch.range(at: 1) : lastMatch.range
        
        // substring
        let lastNumberString = nsString.substring(with: matchRange)
        guard let lastNumber = Double(lastNumberString) else { return false }
        
        // tính product và định dạng
        let product = lastNumber * multiplier
        let productString = formatResult(val: product)
        
        // thay thế phần chuỗi cũ bằng kết quả
        let newWorking = nsString.replacingCharacters(in: matchRange, with: productString)
        visiableWorking = newWorking
        return true
    }
}

#Preview {
    ContentView()
}

