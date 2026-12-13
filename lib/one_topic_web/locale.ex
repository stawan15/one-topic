defmodule OneTopicWeb.Locale do
  @moduledoc """
  A small two-language dictionary for the public site.

  The app supports English (`en`) and Thai (`th`). The locale is stored in the
  session cookie, so every LiveView can pick it up from `session["locale"]`.
  """

  @locales ~w(en th)
  @default "en"

  @thai_months ~w(
    มกราคม กุมภาพันธ์ มีนาคม เมษายน พฤษภาคม มิถุนายน
    กรกฎาคม สิงหาคม กันยายน ตุลาคม พฤศจิกายน ธันวาคม
  )

  @categories %{
    "en" => %{
      "World" => "World",
      "Politics" => "Politics",
      "Technology" => "Technology",
      "Cyber" => "Cyber",
      "Science" => "Science",
      "Business" => "Business",
      "Health" => "Health",
      "Sports" => "Sports",
      "Culture" => "Culture",
      "About" => "About"
    },
    "th" => %{
      "World" => "ต่างประเทศ",
      "Politics" => "การเมือง",
      "Technology" => "เทคโนโลยี",
      "Cyber" => "ไซเบอร์",
      "Science" => "วิทยาศาสตร์",
      "Business" => "เศรษฐกิจ",
      "Health" => "สุขภาพ",
      "Sports" => "กีฬา",
      "Culture" => "วัฒนธรรม",
      "About" => "เกี่ยวกับ"
    }
  }

  @translations %{
    "en" => %{
      nav_today: "Today",
      nav_brief: "Brief",
      nav_news: "News",
      nav_archive: "Archive",
      nav_about: "About",
      nav_swipe: "Swipe",
      nav_subscribe: "Subscribe",
      view_site: "View site",
      footer_tagline: "One important story a day. About 90 seconds. No endless feed.",
      today_title: "Today's brief",
      today_sidebar_label: "Today's brief",
      today_sidebar_text: "One topic. About 90 seconds. Then back to your day.",
      inbox_title: "Want it in your inbox?",
      inbox_text: "A short email each morning. No feed, no noise.",
      inbox_footnote: "Want the full story? The sources are at the bottom of every brief.",
      no_brief_title: "No brief yet",
      no_brief_text:
        "The next topic is being prepared. Check back soon, or read a previous brief.",
      browse_archive: "Browse the archive",
      mode_quick: "1 min",
      mode_full: "3 min",
      listen: "Listen",
      stop: "Stop",
      mode_quick_hint: "Summary and 3 bullets.",
      mode_full_hint: "Full brief: context, words, and sources.",
      what_happened: "What happened",
      why_it_matters: "Why it matters",
      words_to_know: "Words to know",
      sources: "Sources",
      summary_note: "This is a short summary, not the full article.",
      read_original: "Read the original at %{source}",
      source_fallback: "the source",
      end_title: "That's the brief",
      end_text: "You're done. One topic is enough.",
      previous_brief: "Previous brief",
      get_by_email: "Get it by email",
      read_brief: "Read the brief",
      not_found: "Not found",
      brief_not_here: "This brief is not here.",
      brief_not_here_text:
        "It may still be a draft, or the link may be old. The archive has every published brief.",
      all_briefs: "All briefs",
      archive_title: "Archive",
      archive_heading: "Every brief, newest first.",
      archive_text:
        "One important topic from each day. Read in 90 seconds. No feed, no endless scroll.",
      archive_empty: "No briefs yet. The first one is on its way.",
      about_title: "About",
      about_heading: "The news, one topic at a time.",
      about_p1:
        "One Topic is a short daily news brief. It picks one important story and explains it in simple English. The goal is to help you understand one thing well in about 90 seconds.",
      about_p2:
        "There is no endless feed here. You read one topic, and you are done. If you want more, the sources are at the bottom of every brief.",
      about_stat1: "90 sec",
      about_stat1_text: "The full brief, including why it matters and the words to know.",
      about_stat2: "One topic",
      about_stat2_text:
        "No feed. No infinite scroll. One important story, then back to your day.",
      about_stat3: "Simple English",
      about_stat3_text: "Short sentences, common words, and a small glossary for the hard ones.",
      about_sources_title: "Where the news comes from",
      about_sources_text:
        "Headlines come from public RSS feeds from publishers such as BBC, The Guardian, NPR, Al Jazeera, Ars Technica, NASA, and ESPN. The editor picks one story, checks the facts, and writes the final brief. One Topic does not copy the full article. Every brief links to the original source so you can read more.",
      about_made_title: "How the briefs are made",
      about_made_text:
        "A human chooses the story and publishes the brief. AI tools may help with a first draft, but they do not publish by themselves. Names, numbers, and claims are checked before a brief goes live.",
      about_english_title: "A note on English",
      about_english_text:
        "The briefs use short sentences and common words. Difficult words are explained in \"Words to know\". You can also press Listen to hear the brief read aloud by your browser.",
      about_cta_title: "One short email each morning.",
      about_cta_text: "Get the day's brief in your inbox. Unsubscribe anytime.",
      subscribe_title: "Subscribe",
      subscribe_heading: "One topic. One email. 90 seconds.",
      subscribe_intro:
        "Get the day's most important story in simple English. One email each morning. Unsubscribe anytime.",
      subscribe_point1: "One topic, not an endless feed.",
      subscribe_point2: "Simple English, with a small \"words to know\" list.",
      subscribe_point3: "Read it, listen to it, or skim the 3 bullets.",
      subscribe_privacy:
        "We only use your email to send the daily brief. No ads, no tracking pixels, no sharing your address.",
      subscribe_form_title: "Get the next brief",
      subscribe_form_text: "Enter your email. We will send one confirmation link.",
      email_label: "Email address",
      email_placeholder: "you@example.com",
      subscribe_button: "Subscribe",
      subscribe_note: "One email each morning. No ads. Unsubscribe anytime.",
      check_inbox_title: "Check your inbox",
      check_inbox_text: "We sent a confirmation link to %{email}. Click it to join.",
      check_inbox_note: "When you confirm, you will start getting the next morning brief.",
      dev_mailbox_prefix: "Development: open the local mailbox at",
      already_title: "You're already subscribed",
      already_text: "%{email} is on the list. See you tomorrow morning.",
      read_today: "Read today's brief",
      subscribe_error: "We could not send the email. Please try again.",
      confirm_success: "Your email is confirmed. See you tomorrow morning.",
      confirm_invalid: "This confirmation link is not valid.",
      unsubscribe_success: "You have been unsubscribed.",
      unsubscribe_invalid: "This unsubscribe link is not valid.",
      email_confirm_subject: "Confirm your One Topic subscription",
      email_confirm_heading: "One story a day. About 90 seconds.",
      email_confirm_body:
        "Confirm your email address to get the daily brief. You can unsubscribe at any time.",
      email_confirm_button: "Confirm my email",
      email_confirm_fallback: "If the button does not work, copy this link into your browser:",
      email_confirm_ignore:
        "If you did not ask for this, ignore this email. You can also unsubscribe.",
      email_unsubscribe: "Unsubscribe",
      email_daily_subject: "Today: %{title}",
      email_what_happened: "What happened",
      email_why_it_matters: "Why it matters",
      email_words_to_know: "Words to know",
      email_source_note: "This is a short summary, not the full article.",
      email_read_original: "Read the original at %{source}",
      email_read_online: "Read online",
      email_daily_footer: "You get this email because you confirmed your address on One Topic.",
      email_text_tagline: "One important story a day. About 90 seconds.",
      email_text_confirm: "Confirm your email:",
      email_text_ignore: "If you did not ask for this, you can ignore this email.",
      news_heading: "What's happening now.",
      news_intro:
        "Real headlines from Thai and world sources, including cyber and CVE news. Swipe left for the next story, tap to open the original.",
      news_filter_all: "All",
      news_filter_th: "Thai",
      news_filter_en: "World",
      news_filter_cyber: "Cyber",
      news_empty: "No headlines yet. Try again after the next fetch.",
      news_read_original: "Read the original",
      news_source: "Source",
      news_open_hint: "Tap to open the original",
      news_brief_link: "Read today's brief",
      news_cta_title: "Swipe the latest news",
      news_cta_text:
        "Real headlines from Thai and world sources, including cyber and CVE. Tap to open the original.",
      time_just_now: "just now",
      time_minutes_ago: "%{count} min ago",
      time_hours_ago: "%{count} hr ago",
      time_days_ago: "%{count} days ago",
      swipe_title: "Swipe",
      swipe_heading: "One card. One story.",
      swipe_intro:
        "Swipe left for the next brief, right to go back. Tap a card to read the full brief.",
      swipe_empty: "No briefs to swipe yet.",
      swipe_prev: "Back",
      swipe_next: "Next",
      swipe_read: "Read",
      swipe_left_hint: "Swipe left = next",
      swipe_right_hint: "Swipe right = back",
      swipe_tap_hint: "Tap to read",
      swipe_progress: "Story %{current} of %{total}",
      latest_headlines: "Latest headlines",
      swipe_all_news: "Swipe all headlines",
      archive_index_label: "Index",
      archive_all_categories: "All",
      today_end_line: "That’s today. One topic is enough.",
      subscribe_poster_heading: "One email. One story. 90 seconds.",
      subscribe_confirmed_stamp: "SENT",
      subscribe_already_stamp: "CONFIRMED",
      about_human_promise: "A human publishes every brief.",
      about_principles_label: "Three principles",
      about_sources_index: "Sources we monitor",
      source_stamp_label: "Source record",
      edition_label: "Daily edition",
      cyber_desk_label: "Cyber desk",
      badge_no_ads: "No ads",
      badge_90_sec: "90 sec",
      newspaper_masthead_sub: "The Daily 90-Second Broadsheet",
      newspaper_dispatch: "Morning Dispatch",
      newspaper_clip_label: "Home Delivery Coupon",
      brief_preparing:
        "Preparing today's brief from the latest headlines — this page updates automatically..."
    },
    "th" => %{
      nav_today: "วันนี้",
      nav_brief: "บรีฟ",
      nav_news: "ข่าว",
      nav_archive: "คลังข่าว",
      nav_about: "เกี่ยวกับ",
      nav_swipe: "ปัดอ่าน",
      nav_subscribe: "สมัครรับข่าว",
      view_site: "ดูเว็บไซต์",
      footer_tagline: "หนึ่งเรื่องสำคัญต่อวัน อ่านจบใน 90 วินาที ไม่มีฟีดไม่รู้จบ",
      today_title: "บรีฟวันนี้",
      today_sidebar_label: "บรีฟวันนี้",
      today_sidebar_text: "หนึ่งเรื่อง ประมาณ 90 วินาที แล้วกลับไปใช้ชีวิตของคุณ",
      inbox_title: "อยากรับทางอีเมลไหม",
      inbox_text: "อีเมลสั้น ๆ ทุกเช้า ไม่มีฟีด ไม่มีเสียงรบกวน",
      inbox_footnote: "อยากอ่านเต็ม ๆ? แหล่งข่าวอยู่ท้ายบรีฟทุกฉบับ",
      no_brief_title: "ยังไม่มีบรีฟ",
      no_brief_text: "เรื่องถัดไปกำลังเตรียมอยู่ กลับมาใหม่ หรืออ่านบรีฟก่อนหน้าก็ได้",
      browse_archive: "ดูคลังข่าว",
      mode_quick: "1 นาที",
      mode_full: "3 นาที",
      listen: "ฟัง",
      stop: "หยุด",
      mode_quick_hint: "สรุปและ 3 ประเด็น",
      mode_full_hint: "บรีฟเต็ม: บริบท คำศัพท์ และแหล่งข่าว",
      what_happened: "เกิดอะไรขึ้น",
      why_it_matters: "ทำไมเรื่องนี้สำคัญ",
      words_to_know: "คำน่ารู้",
      sources: "แหล่งข่าว",
      summary_note: "นี่คือสรุปสั้น ไม่ใช่บทความเต็ม",
      read_original: "อ่านต้นฉบับที่ %{source}",
      source_fallback: "แหล่งข่าว",
      end_title: "จบบรีฟแล้ว",
      end_text: "จบแล้ว เรื่องเดียวก็เพียงพอ",
      previous_brief: "เรื่องก่อนหน้า",
      get_by_email: "รับทางอีเมล",
      read_brief: "อ่านบรีฟ",
      not_found: "ไม่พบ",
      brief_not_here: "ไม่พบบรีฟนี้",
      brief_not_here_text: "อาจยังเป็นฉบับร่าง หรือลิงก์อาจเก่าแล้ว คลังข่าวมีบรีฟที่เผยแพร่ทั้งหมด",
      all_briefs: "บรีฟทั้งหมด",
      archive_title: "คลังข่าว",
      archive_heading: "ทุกบรีฟ เรียงจากใหม่ไปเก่า",
      archive_text: "หนึ่งเรื่องสำคัญในแต่ละวัน อ่านจบใน 90 วินาที ไม่มีฟีด ไม่ต้องเลื่อนไม่รู้จบ",
      archive_empty: "ยังไม่มีบรีฟ บรีฟแรกกำลังจะมา",
      about_title: "เกี่ยวกับ",
      about_heading: "ข่าวสาร ทีละเรื่อง",
      about_p1:
        "One Topic คือบรีฟข่าวสั้นประจำวัน เลือกหนึ่งเรื่องสำคัญ แล้วอธิบายด้วยภาษาง่าย ๆ เป้าหมายคือให้คุณเข้าใจหนึ่งเรื่องอย่างดีในประมาณ 90 วินาที",
      about_p2: "ที่นี่ไม่มีฟีดไม่รู้จบ อ่านหนึ่งเรื่องแล้วจบ ถ้าอยากรู้มากกว่านั้น แหล่งข่าวอยู่ท้ายบรีฟทุกฉบับ",
      about_stat1: "90 วินาที",
      about_stat1_text: "บรีฟเต็ม รวมถึงทำไมเรื่องนี้สำคัญและคำน่ารู้",
      about_stat2: "หนึ่งเรื่อง",
      about_stat2_text: "ไม่มีฟีด ไม่มีการเลื่อนไม่รู้จบ หนึ่งเรื่องสำคัญ แล้วกลับไปใช้ชีวิตของคุณ",
      about_stat3: "ภาษาง่าย",
      about_stat3_text: "ประโยคสั้น คำที่ใช้บ่อย และคำศัพท์เล็ก ๆ สำหรับคำยาก",
      about_sources_title: "ข่าวมาจากไหน",
      about_sources_text:
        "พาดหัวข่าวมาจากฟีด RSS สาธารณะของสำนักข่าว เช่น ไทยรัฐ, ข่าวสด, มติชน, ประชาไท, The Standard, ประชาชาติธุรกิจ, อมรินทร์ทีวี และ BBC Thai บรรณาธิการเลือกหนึ่งเรื่อง ตรวจสอบข้อเท็จจริง แล้วเขียนบรีฟฉบับสมบูรณ์ One Topic ไม่คัดลอกบทความเต็ม ทุกบรีฟมีลิงก์ไปยังต้นฉบับเพื่อให้อ่านต่อ",
      about_made_title: "บรีฟถูกทำอย่างไร",
      about_made_text:
        "มนุษย์เป็นคนเลือกเรื่องและเผยแพร่บรีฟ เครื่องมือ AI อาจช่วยร่างฉบับแรกได้ แต่จะไม่เผยแพร่เอง ชื่อ ตัวเลข และข้อกล่าวอ้างจะถูกตรวจสอบก่อนบรีฟออกสู่สาธารณะ",
      about_english_title: "หมายเหตุเรื่องภาษา",
      about_english_text:
        "บรีฟใช้ประโยคสั้นและคำที่ใช้บ่อย คำยากจะอธิบายไว้ใน \"คำน่ารู้\" และคุณกดฟังเพื่อให้เบราว์เซอร์อ่านออกเสียงได้",
      about_cta_title: "อีเมลสั้น ๆ ทุกเช้า",
      about_cta_text: "รับบรีฟประจำวันทางอีเมล ยกเลิกได้ทุกเมื่อ",
      subscribe_title: "สมัครรับข่าว",
      subscribe_heading: "หนึ่งเรื่อง หนึ่งอีเมล 90 วินาที",
      subscribe_intro: "รับเรื่องสำคัญที่สุดของวันด้วยภาษาง่าย ๆ ทางอีเมลทุกเช้า ยกเลิกได้ทุกเมื่อ",
      subscribe_point1: "หนึ่งเรื่อง ไม่ใช่ฟีดไม่รู้จบ",
      subscribe_point2: "ภาษาง่าย พร้อมรายการ \"คำน่ารู้\"",
      subscribe_point3: "อ่าน ฟัง หรือสแกน 3 ประเด็นก็ได้",
      subscribe_privacy: "เราใช้อีเมลของคุณเพื่อส่งบรีฟประจำวันเท่านั้น ไม่มีโฆษณา ไม่มีพิกเซลติดตาม ไม่แชร์ที่อยู่อีเมล",
      subscribe_form_title: "รับบรีฟถัดไป",
      subscribe_form_text: "กรอกอีเมล เราจะส่งลิงก์ยืนยันหนึ่งครั้ง",
      email_label: "อีเมล",
      email_placeholder: "you@example.com",
      subscribe_button: "สมัครรับข่าว",
      subscribe_note: "อีเมลวันละฉบับ ไม่มีโฆษณา ยกเลิกได้ทุกเมื่อ",
      check_inbox_title: "เช็กกล่องจดหมาย",
      check_inbox_text: "เราได้ส่งลิงก์ยืนยันไปที่ %{email} กดลิงก์เพื่อสมัคร",
      check_inbox_note: "เมื่อยืนยันแล้ว คุณจะเริ่มได้รับบรีฟเช้าวันถัดไป",
      dev_mailbox_prefix: "โหมดพัฒนา: เปิดกล่องจดหมายในเครื่องที่",
      already_title: "คุณสมัครรับข่าวอยู่แล้ว",
      already_text: "%{email} อยู่ในรายชื่อแล้ว พรุ่งนี้เช้าเจอกัน",
      read_today: "อ่านบรีฟวันนี้",
      subscribe_error: "ส่งอีเมลไม่สำเร็จ กรุณาลองอีกครั้ง",
      confirm_success: "ยืนยันอีเมลแล้ว พรุ่งนี้เช้าเจอกัน",
      confirm_invalid: "ลิงก์ยืนยันนี้ไม่ถูกต้อง",
      unsubscribe_success: "ยกเลิกการรับข่าวแล้ว",
      unsubscribe_invalid: "ลิงก์ยกเลิกนี้ไม่ถูกต้อง",
      email_confirm_subject: "ยืนยันการสมัครรับข่าว One Topic",
      email_confirm_heading: "หนึ่งเรื่องต่อวัน ประมาณ 90 วินาที",
      email_confirm_body: "ยืนยันอีเมลของคุณเพื่อรับบรีฟประจำวัน ยกเลิกได้ทุกเมื่อ",
      email_confirm_button: "ยืนยันอีเมลของฉัน",
      email_confirm_fallback: "หากปุ่มไม่ทำงาน ให้คัดลอกลิงก์นี้ไปวางในเบราว์เซอร์:",
      email_confirm_ignore: "หากคุณไม่ได้สมัคร เพิกเฉยอีเมลนี้ได้ หรือกดยกเลิกด้านล่าง",
      email_unsubscribe: "ยกเลิกการรับข่าว",
      email_daily_subject: "วันนี้: %{title}",
      email_what_happened: "เกิดอะไรขึ้น",
      email_why_it_matters: "ทำไมเรื่องนี้สำคัญ",
      email_words_to_know: "คำน่ารู้",
      email_source_note: "นี่คือสรุปสั้น ไม่ใช่บทความเต็ม",
      email_read_original: "อ่านต้นฉบับที่ %{source}",
      email_read_online: "อ่านออนไลน์",
      email_daily_footer: "คุณได้รับอีเมลนี้เพราะยืนยันที่อยู่ใน One Topic",
      email_text_tagline: "หนึ่งเรื่องสำคัญต่อวัน ประมาณ 90 วินาที",
      email_text_confirm: "ยืนยันอีเมลของคุณ:",
      email_text_ignore: "หากคุณไม่ได้สมัคร เพิกเฉยอีเมลนี้ได้",
      news_heading: "เกิดอะไรขึ้นตอนนี้",
      news_intro:
        "พาดหัวข่าวจริงจากไทยและต่างประเทศ รวมข่าวไซเบอร์และ CVE ปัดซ้ายเพื่อไปเรื่องถัดไป แตะเพื่อเปิดต้นฉบับ",
      news_filter_all: "ทั้งหมด",
      news_filter_th: "ไทย",
      news_filter_en: "ต่างประเทศ",
      news_filter_cyber: "ไซเบอร์",
      news_empty: "ยังไม่มีข่าว ลองใหม่หลังรอบดึงข่าวถัดไป",
      news_read_original: "อ่านต้นฉบับ",
      news_source: "ที่มา",
      news_open_hint: "แตะเพื่อเปิดต้นฉบับ",
      news_brief_link: "อ่านบรีฟวันนี้",
      news_cta_title: "ปัดอ่านข่าวล่าสุด",
      news_cta_text: "ข่าวจริงจากไทยและต่างประเทศ รวมไซเบอร์และ CVE แตะเพื่อเปิดต้นฉบับ",
      time_just_now: "เมื่อสักครู่",
      time_minutes_ago: "%{count} นาทีที่แล้ว",
      time_hours_ago: "%{count} ชั่วโมงที่แล้ว",
      time_days_ago: "%{count} วันที่แล้ว",
      swipe_title: "ปัดอ่าน",
      swipe_heading: "การ์ดเดียว เรื่องเดียว",
      swipe_intro: "ปัดซ้ายเพื่อไปเรื่องถัดไป ปัดขวาเพื่อย้อนกลับ แตะการ์ดเพื่ออ่านบรีฟเต็ม",
      swipe_empty: "ยังไม่มีบรีฟให้ปัด",
      swipe_prev: "ย้อนกลับ",
      swipe_next: "เรื่องถัดไป",
      swipe_read: "อ่าน",
      swipe_left_hint: "ปัดซ้าย = เรื่องถัดไป",
      swipe_right_hint: "ปัดขวา = ย้อนกลับ",
      swipe_tap_hint: "แตะเพื่ออ่าน",
      swipe_progress: "เรื่องที่ %{current} จาก %{total}",
      latest_headlines: "ข่าวล่าสุด",
      swipe_all_news: "ปัดอ่านข่าวทั้งหมด",
      archive_index_label: "ดัชนี",
      archive_all_categories: "ทั้งหมด",
      today_end_line: "จบแล้ว เรื่องเดียวก็พอ",
      subscribe_poster_heading: "หนึ่งอีเมล หนึ่งเรื่อง 90 วินาที",
      subscribe_confirmed_stamp: "ส่งแล้ว",
      subscribe_already_stamp: "ยืนยันแล้ว",
      about_human_promise: "มนุษย์เป็นคนเผยแพร่ทุกบรีฟ",
      about_principles_label: "หลักการ 3 ข้อ",
      about_sources_index: "แหล่งข่าวที่เราติดตาม",
      source_stamp_label: "บันทึกแหล่งข่าว",
      edition_label: "ฉบับประจำวัน",
      cyber_desk_label: "ข่าวไซเบอร์",
      badge_no_ads: "ไร้โฆษณา",
      badge_90_sec: "90 วินาที",
      newspaper_masthead_sub: "หนังสือพิมพ์ฉบับย่อ อ่านจบใน 90 วินาที",
      newspaper_dispatch: "ฉบับเช้าวันนี้",
      newspaper_clip_label: "คูปองรับหนังสือพิมพ์รายวัน",
      brief_preparing: "กำลังสรุปบรีฟวันนี้จากข่าวล่าสุดให้อัตโนมัติ หน้านี้จะอัปเดตเองในไม่กี่วินาที..."
    }
  }

  def locales, do: @locales
  def default, do: @default

  def normalize(locale) when locale in @locales, do: locale
  def normalize(_locale), do: @default

  def from_session(session) when is_map(session), do: normalize(session["locale"])
  def from_session(_session), do: @default

  def t(locale, key) do
    Map.get(@translations[normalize(locale)], key) ||
      Map.get(@translations[@default], key) ||
      to_string(key)
  end

  def t(locale, key, bindings) when is_map(bindings) do
    Enum.reduce(bindings, t(locale, key), fn {name, value}, text ->
      String.replace(text, "%{#{name}}", to_string(value))
    end)
  end

  def category(locale, category) do
    get_in(@categories, [normalize(locale), category]) || category || ""
  end

  def level("th", level), do: "ระดับ #{level}"
  def level(_locale, level), do: "#{level} English"

  def reading_time("th", seconds) when seconds < 120, do: "อ่าน #{seconds} วินาที"
  def reading_time("th", seconds), do: "อ่าน #{max(1, round(seconds / 60))} นาที"

  def reading_time(_locale, seconds) when seconds < 120, do: "#{seconds} sec read"
  def reading_time(_locale, seconds), do: "#{max(1, round(seconds / 60))} min read"

  def format_date("th", %Date{} = date) do
    "#{date.day} #{Enum.at(@thai_months, date.month - 1)} #{date.year + 543}"
  end

  def format_date(_locale, %Date{} = date), do: Calendar.strftime(date, "%A, %d %B %Y")

  def language_label("th"), do: "ไทย"
  def language_label(_locale), do: "EN"

  @category_dots %{
    "World" => "#FF5A3C",
    "Politics" => "#8B949E",
    "Technology" => "#5B8DEF",
    "Cyber" => "#27C48B",
    "Science" => "#2BA4AE",
    "Business" => "#E2A644",
    "Health" => "#E85D88",
    "Sports" => "#46B362",
    "Culture" => "#9B7BF7",
    "About" => "#8E877B"
  }

  def category_dot_color(category), do: Map.get(@category_dots, category, "#6E675B")

  @category_art %{
    "World" => "/images/art/cat-world.jpg",
    "Politics" => "/images/art/cat-world.jpg",
    "Technology" => "/images/art/cat-tech.jpg",
    "Cyber" => "/images/art/cat-cyber.jpg",
    "Science" => "/images/art/cat-tech.jpg",
    "Business" => "/images/art/editor-desk.jpg",
    "Health" => "/images/art/cat-culture.jpg",
    "Sports" => "/images/art/cat-culture.jpg",
    "Culture" => "/images/art/cat-culture.jpg",
    "About" => "/images/art/editor-desk.jpg"
  }

  def category_art(category), do: Map.get(@category_art, category, "/images/art/editor-desk.jpg")
end
