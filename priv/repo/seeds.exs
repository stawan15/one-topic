# Demo content for One Topic.
#
# These are accurate explainers and a welcome brief, not breaking news.
# Replace them with real daily topics from the admin page.

import Ecto.Query

alias OneTopic.News
alias OneTopic.News.{DefaultSources, Topic}
alias OneTopic.Repo

today = Date.utc_today()

seed = fn attrs, glossary_terms ->
  if Repo.exists?(from t in Topic, where: t.slug == ^attrs.slug) do
    IO.puts("Skipping #{attrs.slug} (already exists)")
  else
    case News.save_topic(%Topic{}, attrs, glossary_terms) do
      {:ok, topic} ->
        IO.puts("Seeded: #{topic.title}")

      {:error, changeset} ->
        raise "Could not seed #{attrs.slug}: #{inspect(changeset.errors)}"
    end
  end
end

seed.(
  %{
    title: "Welcome to One Topic",
    slug: "welcome-to-one-topic",
    summary: "One Topic gives you one important news story each day in about 90 seconds.",
    bullets: [
      "One topic, not an endless feed.",
      "Simple English, short sentences.",
      "Read it, listen to it, or get it by email."
    ],
    why_matters:
      "The news can feel too big and too fast. One Topic helps you understand one thing well. Then you can go back to your day.",
    category: "About",
    level: "A2",
    locale: "en",
    read_seconds: 60,
    source_name: "One Topic",
    source_url: nil,
    published_on: today,
    status: :published
  },
  [
    %{term: "brief", definition: "A short summary of the important parts."},
    %{term: "topic", definition: "The subject you are reading about."}
  ]
)

seed.(
  %{
    title: "Why the ocean is getting warmer",
    slug: "why-the-ocean-is-getting-warmer",
    summary:
      "The ocean absorbs most of the extra heat on Earth. Warmer water changes life in the sea.",
    bullets: [
      "The ocean takes in about 90% of the extra heat.",
      "Warmer water can harm coral reefs.",
      "Warm water takes up more space, so sea levels rise."
    ],
    why_matters:
      "Millions of people get food and work from the ocean. Warmer water can change fishing, weather, and coastlines.",
    category: "Science",
    level: "B1",
    locale: "en",
    read_seconds: 90,
    source_name: "NASA",
    source_url: "https://science.nasa.gov/climate-change/evidence/",
    published_on: Date.add(today, -1),
    status: :published
  },
  [
    %{term: "absorb", definition: "To take in something, like heat or water."},
    %{
      term: "coral reef",
      definition: "A large structure in the sea made by tiny animals. Many fish live there."
    }
  ]
)

seed.(
  %{
    title: "What is inflation?",
    slug: "what-is-inflation",
    summary: "Inflation means prices are going up. Your money buys less than before.",
    bullets: [
      "Inflation is the rate at which prices rise.",
      "It is measured by tracking the price of many common goods.",
      "Central banks often raise interest rates to slow it down."
    ],
    why_matters:
      "Inflation changes how much you can buy. It affects food, rent, travel, and savings. It is one reason prices feel different each year.",
    category: "Business",
    level: "B1",
    locale: "en",
    read_seconds: 90,
    source_name: "IMF",
    source_url:
      "https://www.imf.org/en/Publications/fandd/issues/Series/Back-to-Basics/Inflation",
    published_on: Date.add(today, -2),
    status: :published
  },
  [
    %{term: "inflation", definition: "A general rise in prices over time."},
    %{
      term: "interest rate",
      definition: "The price you pay to borrow money, or the money you earn by saving it."
    }
  ]
)

seed.(
  %{
    title: "ยินดีต้อนรับสู่ One Topic",
    slug: "th-welcome-to-one-topic",
    summary: "One Topic พาคุณอ่านหนึ่งเรื่องสำคัญต่อวัน ด้วยภาษาง่าย ๆ ในประมาณ 90 วินาที",
    bullets: [
      "หนึ่งเรื่องสำคัญ ไม่ใช่ฟีดไม่รู้จบ",
      "ภาษาง่าย ประโยคสั้น",
      "อ่าน ฟัง หรือรับทางอีเมลก็ได้"
    ],
    why_matters: "ข่าวอาจรู้สึกใหญ่และเร็วเกินไป One Topic ช่วยให้คุณเข้าใจหนึ่งเรื่องอย่างดี แล้วกลับไปใช้ชีวิตของคุณ",
    category: "About",
    level: "A2",
    locale: "th",
    read_seconds: 60,
    source_name: "One Topic",
    source_url: nil,
    published_on: today,
    status: :published
  },
  [
    %{term: "บรีฟ", definition: "สรุปสั้น ๆ ของส่วนสำคัญ"},
    %{term: "หัวข้อ", definition: "เรื่องที่คุณกำลังอ่าน"}
  ]
)

seed.(
  %{
    title: "ทำไมมหาสมุทรจึงอุ่นขึ้น",
    slug: "th-why-the-ocean-is-getting-warmer",
    summary: "มหาสมุทรดูดซับความร้อนส่วนใหญ่ของโลก น้ำที่อุ่นขึ้นเปลี่ยนชีวิตในทะเล",
    bullets: [
      "มหาสมุทรดูดซับความร้อนส่วนเกินประมาณ 90%",
      "น้ำที่อุ่นขึ้นทำลายแนวปะการังได้",
      "น้ำอุ่นขยายตัว จึงทำให้ระดับน้ำทะเลสูงขึ้น"
    ],
    why_matters: "ผู้คนหลายล้านคนได้อาหารและงานจากมหาสมุทร น้ำที่อุ่นขึ้นอาจเปลี่ยนการประมง สภาพอากาศ และชายฝั่ง",
    category: "Science",
    level: "B1",
    locale: "th",
    read_seconds: 90,
    source_name: "NASA",
    source_url: "https://science.nasa.gov/climate-change/evidence/",
    published_on: Date.add(today, -1),
    status: :published
  },
  [
    %{term: "ดูดซับ", definition: "รับสิ่งหนึ่งไว้ เช่น ความร้อนหรือน้ำ"},
    %{
      term: "แนวปะการัง",
      definition: "โครงสร้างใหญ่ในทะเลที่เกิดจากสัตว์ตัวเล็ก ๆ ปลาหลายชนิดอาศัยอยู่ที่นั่น"
    }
  ]
)

seed.(
  %{
    title: "เงินเฟ้อคืออะไร",
    slug: "th-what-is-inflation",
    summary: "เงินเฟ้อหมายถึงราคาสินค้าสูงขึ้น เงินของคุณจึงซื้อของได้น้อยลง",
    bullets: [
      "เงินเฟ้อคืออัตราที่ราคาสินค้าเพิ่มขึ้น",
      "วัดได้จากการติดตามราคาสินค้าทั่วไปหลายชนิด",
      "ธนาคารกลางมักขึ้นดอกเบี้ยเพื่อชะลอเงินเฟ้อ"
    ],
    why_matters:
      "เงินเฟ้อเปลี่ยนจำนวนของที่คุณซื้อได้ ส่งผลต่ออาหาร ค่าเช่า การเดินทาง และเงินออม นี่คือเหตุผลหนึ่งที่ราคารู้สึกต่างจากปีก่อน",
    category: "Business",
    level: "B1",
    locale: "th",
    read_seconds: 90,
    source_name: "IMF",
    source_url:
      "https://www.imf.org/en/Publications/fandd/issues/Series/Back-to-Basics/Inflation",
    published_on: Date.add(today, -2),
    status: :published
  },
  [
    %{term: "เงินเฟ้อ", definition: "ราคาสินค้าโดยทั่วไปสูงขึ้นเมื่อเวลาผ่านไป"},
    %{term: "ดอกเบี้ย", definition: "ราคาที่คุณจ่ายเมื่อกู้เงิน หรือเงินที่คุณได้จากการออม"}
  ]
)

inserted = DefaultSources.seed!()
IO.puts("Seeded #{inserted} new RSS source(s) (#{length(DefaultSources.all())} total curated).")
