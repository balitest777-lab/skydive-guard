import SwiftUI

struct Statistics:View {
    @ObservedObject var model:Monitor
    let accent:Color
    @State private var span=1
    @State private var offset=0
    @State private var selected:Int?
    @State private var ledger=false
    @State private var proposed:Cycle?
    private var resetChoice:Binding<Cycle> {
        Binding(get:{ model.reset },set:{ next in
            guard next != model.reset else {return}
            let start=Usage.period(next,now,0,c).start
            if model.entries.contains(where:{$0.date < start}) {proposed=next}
            else {model.reset=next}
        })
    }
    @State private var first=Usage.calendar.date(byAdding:.day,value:-29,to:Usage.calendar.startOfDay(for:Date()))!
    @State private var last=Usage.calendar.startOfDay(for:Date())
    private var c:Calendar {Usage.calendar}
    private var lang:Language {model.language}
    private func t(_ ru:String,_ en:String)->String {lang.text(ru,en)}
    private var now:Date {model.todayDate}
    private var oldest:Date {Usage.archiveStart(now,c)}
    private var interval:DateInterval {
        if span==2 {
            let a=c.startOfDay(for:max(first,oldest)),b=c.startOfDay(for:min(last,now))
            return DateInterval(start:min(a,b),end:c.date(byAdding:.day,value:1,to:b)!)
        }
        let standard=Usage.period(span==0 ? .week:.month,now,offset,c)
        return DateInterval(start:max(oldest,standard.start),end:max(oldest,standard.end))
    }
    private var title:String {
        if span==1 {return lang.monthTitle(interval.start)}
        return lang.shortDate(interval.start)+" – "+lang.shortDate(interval.end.addingTimeInterval(-1),year:true)
    }
    var body:some View {
        VStack(alignment:.leading,spacing:12) {
            HStack {
                Picker(t("Период","Period"),selection:$span) {
                    Text(t("Неделя","Week")).tag(0)
                    Text(t("Месяц","Month")).tag(1)
                    Text(t("Даты","Dates")).tag(2)
                }.pickerStyle(.segmented).labelsHidden().disabled(ledger)
                Spacer()
                Button(ledger ? t("График","Chart"):t("Сеансы","Sessions")) {ledger.toggle()}
            }
            if ledger { journal } else {
                dateControls
                chart(model.liveUsage.bars(interval,c))
            }
            Spacer(minLength:0)
            Divider()
            HStack {
                Text(t("Сброс журнала","Reset session log")).fontWeight(.medium)
                Spacer()
                Picker(t("Сброс журнала","Reset session log"),selection:resetChoice) {
                    Text(t("Каждый понедельник","Every Monday")).tag(Cycle.week)
                    Text(t("1-го числа месяца","First of each month")).tag(Cycle.month)
                }.labelsHidden().frame(width:209)
            }
            Text(t("При сбросе удаляются строки журнала. Суммы по дням хранятся за текущий и 12 прошлых месяцев. Время включает паузы.",
                   "Reset clears session details. Daily totals stay for the current month and 12 previous months. Time includes pauses."))
                .font(.system(size:12)).foregroundStyle(.primary.opacity(0.74)).fixedSize(horizontal:false,vertical:true)
        }
        .alert(t("Изменить период сброса?","Change reset schedule?"),
               isPresented:Binding(get:{proposed != nil},set:{if !$0 { proposed=nil }}),
               presenting:proposed) { cycle in
            Button(t("Изменить","Change"),role:.destructive) { model.reset=cycle }
            Button(t("Отмена","Cancel"),role:.cancel) {}
        } message:{ _ in
            Text(t("Строки до начала нового периода удалятся из журнала. Итоги по дням и график сохранятся.",
                   "Sessions before the new period will be removed from the log. Daily totals and charts will be kept."))
        }
        .onAppear {span=model.reset == .week ? 0:1}
        .onChange(of:span) { _,_ in offset=0;selected=nil }
        .onChange(of:model.reset) { _,cycle in span=cycle == .week ? 0:1;offset=0;selected=nil}
        .onChange(of:model.todayDate) {_,_ in offset=0;selected=nil}
    }
    @ViewBuilder private var dateControls:some View {
        if span==2 {
            HStack {
                DatePicker(t("С","From"),selection:$first,in:oldest...max(oldest,min(last,now)),displayedComponents:.date)
                Spacer()
                DatePicker(t("По","To"),selection:$last,in:min(c.startOfDay(for:first),now)...now,displayedComponents:.date)
            }.onChange(of:first){_,_ in selected=nil}.onChange(of:last){_,_ in selected=nil}
        } else {
            HStack {
                Button {offset-=1;selected=nil} label:{Image(systemName:"chevron.left")}
                    .disabled(interval.start<=oldest).accessibilityLabel(t("Предыдущий период","Previous period"))
                Spacer()
                Text(title).font(.system(size:15,weight:.semibold))
                Spacer()
                Button {offset+=1;selected=nil} label:{Image(systemName:"chevron.right")}
                    .disabled(offset>=0).accessibilityLabel(t("Следующий период","Next period"))
            }
        }
    }
    private func ranged(_ bar:Usage.Bar)->String {
        if c.dateComponents([.day],from:bar.start,to:bar.end).day == 1 {return lang.shortDate(bar.start)}
        return lang.shortDate(bar.start)+" – "+lang.shortDate(bar.end.addingTimeInterval(-1))
    }
    private func chart(_ bars:[Usage.Bar])->some View {
        let total=bars.reduce(0){$0+$1.seconds}
        let visits=bars.reduce(0){$0+$1.sessions}
        let active=bars.filter{$0.seconds>0}.count
        let peak=max(1,bars.map(\.seconds).max() ?? 0)
        let pick=selected.flatMap{bars.indices.contains($0) ? $0:nil} ?? bars.firstIndex{$0.seconds==peak} ?? 0
        let group=bars.count>0 && c.dateComponents([.day],from:bars[0].start,to:bars[0].end).day != 1
        return VStack(alignment:.leading,spacing:10) {
            HStack {
                metric(t("Всего времени","Total time"),lang.duration(total))
                Spacer()
                metric(t("Сеансов","Sessions"),String(visits))
                Spacer()
                metric(group ? t("Пик за отрезок","Peak interval"):t("Активных дней","Active days"),group ? lang.duration(total==0 ? 0:peak):String(active))
            }
            if total==0 {
                VStack(spacing:7) {
                    Image(systemName:"chart.bar").foregroundStyle(accent).font(.system(size:25))
                    Text(t("В этом периоде сеансов нет","No sessions in this period")).fontWeight(.medium)
                    Text(t("Начните сеанс или выберите другие даты.","Start a session or choose a different date range."))
                        .font(.system(size:12)).foregroundStyle(.secondary)
                }.frame(maxWidth:.infinity,minHeight:140,maxHeight:.infinity)
            } else {
                HStack(spacing:0) {
                    ForEach(Array(bars.enumerated()),id:\.element.id) { index,bar in
                        let future=bar.start>now
                        let amount=CGFloat(bar.seconds)/CGFloat(peak)
                        let label=span==0 ? lang.weekday(bar.start,c) : String(c.component(.day,from:bar.start))
                        let show=bars.count<=9 || (index%max(1,Int(ceil(Double(bars.count)/6)))==0)
                        Button {selected=index} label:{
                            VStack(spacing:5) {
                                ZStack(alignment:.bottom) {
                                    RoundedRectangle(cornerRadius:4).fill(Color.primary.opacity(future ? 0.025:0.055))
                                    RoundedRectangle(cornerRadius:4)
                                        .fill(index == pick ? accent:accent.opacity(0.50))
                                        .frame(height:bar.seconds==0 ? 0:max(3,amount*96))
                                }.frame(maxWidth:34).frame(height:96)
                                Text(show ? label:" ").font(.system(size:10.5)).foregroundStyle(.primary.opacity(0.75))
                                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.78)
                            }.padding(.horizontal,bars.count>20 ? 1.5:2).frame(maxWidth:.infinity).contentShape(Rectangle())
                        }.buttonStyle(.plain).disabled(future)
                            .help(ranged(bar)+" · "+lang.duration(bar.seconds))
                            .accessibilityLabel(ranged(bar)+" "+lang.duration(bar.seconds))
                    }
                }.frame(maxHeight:.infinity,alignment:.center)
                if bars.indices.contains(pick) {
                    HStack {
                        Image(systemName:"chart.bar.fill").foregroundStyle(accent)
                        Text(ranged(bars[pick])).fontWeight(.medium)
                        Spacer()
                        Text(lang.duration(bars[pick].seconds)).fontWeight(.semibold)
                        Text("· "+t("Сеансов ","Sessions ")+String(bars[pick].sessions)).foregroundStyle(.secondary)
                    }.font(.system(size:12.5))
                }
            }
        }.padding(.horizontal,14).padding(.vertical,12)
            .background(accent.opacity(0.063),in:RoundedRectangle(cornerRadius:14))
    }
    private func metric(_ label:String,_ value:String)->some View {
        VStack(alignment:.leading,spacing:4) {
            Text(label).foregroundStyle(.primary.opacity(0.72)).font(.system(size:12))
            Text(value).font(.system(size:19,weight:.semibold,design:.rounded)).monospacedDigit()
        }
    }
    private var journal:some View {
        VStack(alignment:.leading,spacing:10) {
            Text(model.reset == .week ? t("Текущая неделя","This week"):t("Текущий месяц","This month"))
                .font(.system(size:15,weight:.semibold))
            if model.entries.isEmpty {
                Text(t("Журнал пока пуст","The log is empty")).frame(maxWidth:.infinity,maxHeight:.infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing:10) {
                        ForEach(model.entries) { e in
                            HStack {
                                Text(e.date,format:.dateTime.day().month(.abbreviated).hour().minute())
                                    .foregroundStyle(.secondary).frame(width:143,alignment:.leading)
                                Text(model.local(e.reason.rawValue)).lineLimit(1)
                                Spacer()
                                Text(clockText(e.duration)).monospacedDigit().fontWeight(.medium)
                            }.font(.system(size:12.5))
                        }
                    }
                }
            }
        }
    }
}
