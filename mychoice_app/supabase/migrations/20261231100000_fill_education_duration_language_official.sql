-- Isi durasi dan bahasa Education dari halaman resmi penyedia.
-- Diperiksa 31 Desember 2026 dari halaman program resmi Coursera
-- (teks "Taught in ..." dan durasi resmi halaman program) dan
-- halaman akademi resmi Dicoding (JSON-LD inLanguage).
-- Hanya mengisi atribut yang kosong. Tidak ada nilai asumsi.
-- Sumber per baris tercatat di komentar di atas setiap UPDATE.

begin;

-- Coursera: https://www.coursera.org/learn/googlecloud-getting-started-with-the-vertex-ai-gemini-1-5-pro-model-i43mr
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'daf63aca-a103-4762-976c-9b410757d260' and id_sub_kategori = 8 and nama_pilihan = 'Getting started with the Vertex AI Gemini 1.5 Pro Model';
-- Coursera: https://www.coursera.org/learn/secure-repeatable-delivery-with-terraform-and-vault
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '2d21da59-b4dd-47cd-b502-62aa04e96b37' and id_sub_kategori = 8 and nama_pilihan = 'Secure, Repeatable Delivery with Terraform and Vault';
-- Coursera: https://www.coursera.org/learn/spss-apply-interpret-logistic-regression-models
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 hours 34 minutes') where id_pilihan_katalog = '49092931-fd5c-4ac1-81c1-87e5b325d456' and id_sub_kategori = 8 and nama_pilihan = 'SPSS: Apply & Interpret Logistic Regression Models';
-- Coursera: https://www.coursera.org/learn/googlecloud-securing-compute-engine-applications-and-resources-using-chrom-or1ml
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'c0c810b7-b771-4fdb-870d-bdbe2fb949f5' and id_sub_kategori = 8 and nama_pilihan = 'Securing Compute Engine Applications and Resources using Chrome Enterprise Premium';
-- Coursera: https://www.coursera.org/learn/wiley-how-to-measure-anything-in-cybersecurity-risk
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '7c79d7b5-a4aa-4528-8bd1-514c80d709bf' and id_sub_kategori = 8 and nama_pilihan = 'How to Measure Anything in Cybersecurity Risk';
-- Coursera: https://www.coursera.org/learn/integrer-applications-dashboard-hootsuite
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'French') where id_pilihan_katalog = '051b604b-b643-4dc6-becf-e0351db9739e' and id_sub_kategori = 8 and nama_pilihan = 'Intégrer des applications dans votre Dashboard Hootsuite';
-- Coursera: https://www.coursera.org/learn/overcoming-challenges-in-self-and-society
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '36dc319e-f0d4-47c4-ba4f-99514b6d26f1' and id_sub_kategori = 8 and nama_pilihan = 'Overcoming Challenges in Self and Society';
-- Coursera: https://www.coursera.org/learn/pearson-comptia-linux-v8-essential-administration-tasks
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'a2d6a46e-6c76-48b0-b8ea-0839628730fd' and id_sub_kategori = 8 and nama_pilihan = 'CompTIA Linux+ V8: Essential Administration Tasks';
-- Coursera: https://www.coursera.org/learn/getting-started-with-hootsuite-ar
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Arabic') where id_pilihan_katalog = '5b8a5d19-7856-42da-827f-25c2187cc76f' and id_sub_kategori = 8 and nama_pilihan = 'كيفية استعمال التطبيق هووتسويت';
-- Coursera: https://www.coursera.org/learn/gamification
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '8bfef9a8-a609-4b54-b1be-810f736db1ee' and id_sub_kategori = 8 and nama_pilihan = 'Gamification';
-- Coursera: https://www.coursera.org/learn/pearson-comptia-cybersecurity-analyst-cysa-cs0-003-video-course-2-jt58z
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '15721a03-0a94-4f43-9016-2c75b5493bb3' and id_sub_kategori = 8 and nama_pilihan = 'CompTIA CYSA+ CS0-003: Vulnerability Management';
-- Coursera: https://www.coursera.org/learn/missing-data
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'b71dde1c-18fd-47a8-aa73-8704639ed480' and id_sub_kategori = 8 and nama_pilihan = 'Dealing With Missing Data';
-- Coursera: https://www.coursera.org/learn/cs-fundamentals-3
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '7 hours 38 minutes') where id_pilihan_katalog = 'f8752580-6185-4dfb-a536-694bf093abe2' and id_sub_kategori = 8 and nama_pilihan = 'Unordered Data Structures';
-- Coursera: https://www.coursera.org/learn/googlecloud-migrating-to-cloud-sql-from-amazon-rds-for-mysql-using-databas-lyazm
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '22066d5e-55ef-4014-83ec-12bd0ab9d9cc' and id_sub_kategori = 8 and nama_pilihan = 'Migrating to Cloud SQL from Amazon RDS for MySQL Using Database Migration Service';
-- Coursera: https://www.coursera.org/learn/vital-signs
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '6e95e58c-44b8-405d-8866-5705e814e4b0' and id_sub_kategori = 8 and nama_pilihan = 'Vital Signs: Understanding What the Body Is Telling Us';
-- Coursera: https://www.coursera.org/learn/fintech-disruption
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'a6f2ebee-6cec-4289-abc9-465422615610' and id_sub_kategori = 8 and nama_pilihan = 'FinTech Disruptive Innovation: Implications for Society';
-- Coursera: https://www.coursera.org/learn/googlecloud-develop-code-with-gemini-in-bigquery-l6l2o
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '02e13696-9910-4921-8951-79ceaee66897' and id_sub_kategori = 8 and nama_pilihan = 'Develop Code with Gemini in BigQuery';
-- Coursera: https://www.coursera.org/learn/packt-the-linux-essentials-yafiq
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '240c03f0-1fe4-424b-a209-4133a06e76c9' and id_sub_kategori = 8 and nama_pilihan = 'The Linux Essentials';
-- Coursera: https://www.coursera.org/learn/advanced-computer-vision-with-opencv-for-smart-factories
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'd502035a-b640-4179-bbb7-bad14f524396' and id_sub_kategori = 8 and nama_pilihan = 'Advanced Computer Vision with OpenCV for Smart Factories';
-- Coursera: https://www.coursera.org/learn/pearson-ccnp-enterprise-advanced-routing-enarsi-bgp-deep-dive
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'aaa7c859-fb1a-46a9-8b09-bceebdd86d8c' and id_sub_kategori = 8 and nama_pilihan = 'CCNP Enterprise Advanced Routing ENARSI: BGP Deep Dive';
-- Coursera: https://www.coursera.org/learn/get-started-with-ios-app-development
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'bd96021f-416b-4ed3-8842-b36ec0b4fb6f' and id_sub_kategori = 8 and nama_pilihan = 'Get Started with iOS App Development';
-- Coursera: https://www.coursera.org/learn/create-amazing-macros-in-affinity-photo
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '090e8168-7daa-41de-8b2d-f5a9bdc42346' and id_sub_kategori = 8 and nama_pilihan = 'Create Amazing Macros in Affinity Photo';
-- Coursera: https://www.coursera.org/learn/inteligencia-artificial-generativa-para-docentes
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Spanish', 'duration', '2 weeks at 10 hours a week') where id_pilihan_katalog = '3a642d9e-962c-4018-8ac8-2796a6c719a1' and id_sub_kategori = 8 and nama_pilihan = 'Inteligencia Artificial Generativa para Docentes';
-- Coursera: https://www.coursera.org/learn/packt-data-mining-for-auditors-getting-more-from-data-3n3c3
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '4ffeb533-2dbe-4b04-a039-22732668cf0d' and id_sub_kategori = 8 and nama_pilihan = 'Data Mining for Auditors: Getting More from Data';
-- Coursera: https://www.coursera.org/learn/inventory-management-analyze-optimize-control
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 hours 36 minutes') where id_pilihan_katalog = 'b3b36e6d-eb14-4ab5-9a1d-2761e27a5d06' and id_sub_kategori = 8 and nama_pilihan = 'Inventory Management: Analyze, Optimize & Control';
-- Coursera: https://www.coursera.org/learn/modern-art-ideas
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '98d7b1cc-39c1-47e4-95a5-32cc65e5b782' and id_sub_kategori = 8 and nama_pilihan = 'Modern Art & Ideas';
-- Coursera: https://www.coursera.org/learn/xbox-brand-identity-and-vector-graphics
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '2492d44b-ac51-48a4-957e-aae0a2afcd31' and id_sub_kategori = 8 and nama_pilihan = 'Brand Identity and Vector Graphics';
-- Coursera: https://www.coursera.org/learn/evolvinguniverse
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'c18edad6-2206-4e25-ae8a-bb1089b02658' and id_sub_kategori = 8 and nama_pilihan = 'The Evolving Universe';
-- Coursera: https://www.coursera.org/learn/packt-cybersec-first-responder-cfr-310-x6eph
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '936afadf-c10a-4794-9844-f842355957f4' and id_sub_kategori = 8 and nama_pilihan = 'CyberSec First Responder (CFR-310)';
-- Coursera: https://www.coursera.org/learn/create-survey-analyze-results-with-surveymonkey
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '8763ee15-c2a5-4b1c-bb6e-5bd5e6505a3f' and id_sub_kategori = 8 and nama_pilihan = 'Use SurveyMonkey to Create a Survey and Analyze Results';
-- Coursera: https://www.coursera.org/learn/star-schemas--track-changes
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'ea7edba6-04db-48f6-97df-511158c293ce' and id_sub_kategori = 8 and nama_pilihan = 'Star Schemas & Track Changes';
-- Coursera: https://www.coursera.org/learn/advanced-corporate-finance-strategies
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '763630cf-2ecf-4c6f-8273-bf9649308735' and id_sub_kategori = 8 and nama_pilihan = 'Advanced Corporate Finance Strategies';
-- Coursera: https://www.coursera.org/learn/performing-data-aggregation-using-sql-aggregate-functions
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = '8e532965-f85b-4bb5-b262-b882373c30c6' and id_sub_kategori = 8 and nama_pilihan = 'Performing Data Aggregation using SQL Aggregate Functions';
-- Coursera: https://www.coursera.org/learn/inteligencia-artificial-para-personajes-en-unreal-engine
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Spanish') where id_pilihan_katalog = 'c3be75fd-759b-46ef-b733-146958efe8f1' and id_sub_kategori = 8 and nama_pilihan = 'Inteligencia Artificial para personajes en Unreal Engine';
-- Coursera: https://www.coursera.org/learn/advancing-mask-technology-for-semiconductors
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English') where id_pilihan_katalog = 'd43032fb-660b-4515-aa65-31b47df890fd' and id_sub_kategori = 8 and nama_pilihan = 'Advancing Mask Technology for Semiconductors';
-- Coursera: https://www.coursera.org/professional-certificates/sas-visual-business-analytics
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '48599ead-daab-4a3a-a1d9-40ba552b65e9' and id_sub_kategori = 9 and nama_pilihan = 'SAS Visual Business Analytics';
-- Coursera: https://www.coursera.org/professional-certificates/facebook-social-media-marketing
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '5 months at 10 hours a week') where id_pilihan_katalog = '94baf95e-0aac-4d6f-9a15-a6c60743059d' and id_sub_kategori = 9 and nama_pilihan = 'Meta Social Media Marketing';
-- Coursera: https://www.coursera.org/professional-certificates/hrci-senior-professional-human-resources
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months') where id_pilihan_katalog = 'fabafaf3-5f98-4d9e-8401-0b2846e9b76f' and id_sub_kategori = 9 and nama_pilihan = 'HRCI Senior Professional in Human Resources';
-- Coursera: https://www.coursera.org/professional-certificates/ibm-relational-database-administrator
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '6 months') where id_pilihan_katalog = '412bb1da-4460-45b1-bb42-762a65a02bd4' and id_sub_kategori = 9 and nama_pilihan = 'IBM Relational Database Administrator with GenAI';
-- Coursera: https://www.coursera.org/professional-certificates/microsoft-ai-agents
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = 'ad08e30d-a0fb-4dc3-8b1a-73f4a9fca2ca' and id_sub_kategori = 9 and nama_pilihan = 'Microsoft AI Agents: From Foundations to Applications';
-- Coursera: https://www.coursera.org/professional-certificates/ibm-data-analyst
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months at 10 hours a week') where id_pilihan_katalog = 'b920a95e-9394-4fbc-bd98-b3165d20a9b0' and id_sub_kategori = 9 and nama_pilihan = 'IBM Data Analyst';
-- Coursera: https://www.coursera.org/professional-certificates/microsoft-clinical-informatics-specialist
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = 'd7bcaf8c-9707-4f5d-bdcf-ed12c0a199aa' and id_sub_kategori = 9 and nama_pilihan = 'Microsoft Clinical Informatics Specialist';
-- Coursera: https://www.coursera.org/professional-certificates/microsoft-azure-ai-in-healthcare
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months') where id_pilihan_katalog = 'f1708209-086c-453f-ba69-6f8e27c63c0d' and id_sub_kategori = 9 and nama_pilihan = 'Microsoft Azure AI in Healthcare';
-- Coursera: https://www.coursera.org/professional-certificates/tax-analyst-ai-skills
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = '774630a4-548a-4249-ab98-a0a364b1d9d6' and id_sub_kategori = 9 and nama_pilihan = 'Tax Analyst with AI Skills';
-- Coursera: https://www.coursera.org/professional-certificates/facebook-marketing-analytics
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '7 months at 10 hours a week') where id_pilihan_katalog = 'eedc6f7a-8295-4d7d-8f0f-f400e9a7f3c8' and id_sub_kategori = 9 and nama_pilihan = 'Meta Marketing Analytics';
-- Coursera: https://www.coursera.org/professional-certificates/hrci-human-resource-associate-international
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months') where id_pilihan_katalog = 'c9acaf0b-1cb3-417d-9b8f-6e19c56d739f' and id_sub_kategori = 9 and nama_pilihan = 'HRCI Associate Professional in Human Resources-International';
-- Coursera: https://www.coursera.org/professional-certificates/advanced-personal-trainer
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = 'c0b8428a-7197-48d1-8e42-3508575d636b' and id_sub_kategori = 9 and nama_pilihan = 'Niel Asher Education Advanced Personal Trainer';
-- Coursera: https://www.coursera.org/professional-certificates/microsoft-python-developer
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months at 8 hours a week') where id_pilihan_katalog = 'd5d29f8c-e1bf-4582-9430-98c5ef44c59b' and id_sub_kategori = 9 and nama_pilihan = 'Microsoft Python Development';
-- Coursera: https://www.coursera.org/professional-certificates/aws-cloud-support-associate
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = '5cf5fa46-9c05-42de-8d04-99322d0ac052' and id_sub_kategori = 9 and nama_pilihan = 'AWS Cloud Support Associate';
-- Coursera: https://www.coursera.org/professional-certificates/ibm-lead-ai-transformation-strategy-governance-execution
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = 'c4be9f2d-946f-4420-8c9d-22eb23e5cc4e' and id_sub_kategori = 9 and nama_pilihan = 'IBM Lead AI Transformation: Strategy, Governance & Execution';
-- Coursera: https://www.coursera.org/professional-certificates/diseno-de-experiencia-del-usuario-ux-de-google
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '6 months at 10 hours a week') where id_pilihan_katalog = '9607491e-3ce3-44e5-9eaa-0fbb0370ab82' and id_sub_kategori = 9 and nama_pilihan = 'Diseño de Experiencia del Usuario (UX) de Google';
-- Coursera: https://www.coursera.org/professional-certificates/ibm-data-science
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months at 10 hours a week') where id_pilihan_katalog = 'ef56f6bc-d33f-4676-a83e-c660e5f1ae2f' and id_sub_kategori = 9 and nama_pilihan = 'IBM Data Science';
-- Coursera: https://www.coursera.org/professional-certificates/microsoft-leadership-coaching-and-mentoring-using-ai
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = 'f81a171c-0dc6-4299-b573-12f381976df6' and id_sub_kategori = 9 and nama_pilihan = 'Microsoft Leadership Coaching and Mentoring using AI';
-- Coursera: https://www.coursera.org/professional-certificates/market-reseach-analyst
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months') where id_pilihan_katalog = 'c1006a5a-7295-49ba-98cf-74d98a6ff89d' and id_sub_kategori = 9 and nama_pilihan = 'Marketing Specialist';
-- Coursera: https://www.coursera.org/professional-certificates/microsoft-ai-and-ml-engineering
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '6 months at 7 hours a week') where id_pilihan_katalog = '1be727be-e573-440b-a7ad-101634195ec6' and id_sub_kategori = 9 and nama_pilihan = 'Microsoft AI & ML Engineering';
-- Coursera: https://www.coursera.org/professional-certificates/aws-security-engineer-advanced
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '8b409333-1c3b-4b2a-a463-417d6840576e' and id_sub_kategori = 9 and nama_pilihan = 'AWS Security Engineer Advanced';
-- Coursera: https://www.coursera.org/professional-certificates/snowflake-generative-ai
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '5f9bf3f9-accf-40b6-9c20-b214e6ae2b21' and id_sub_kategori = 9 and nama_pilihan = 'Snowflake Generative AI';
-- Coursera: https://www.coursera.org/professional-certificates/ibm-program-manager
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = '2634121b-9622-414d-a0e0-d935586636db' and id_sub_kategori = 9 and nama_pilihan = 'IBM Program Manager';
-- Coursera: https://www.coursera.org/professional-certificates/libertymutual-insurancesalesagent
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months') where id_pilihan_katalog = '2350ff97-66a2-454d-a6c2-c7521a29939d' and id_sub_kategori = 9 and nama_pilihan = 'Liberty Mutual Insurance Sales Agent';
-- Coursera: https://www.coursera.org/professional-certificates/keller-williams-real-estate-agent
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = '78bd7b52-2858-4323-af3a-f070d38c5fd5' and id_sub_kategori = 9 and nama_pilihan = 'Keller Williams Real Estate Agent';
-- Coursera: https://www.coursera.org/professional-certificates/master-agentic-ai---core-principles-and-real-world-applications
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '53a1d97f-dbf4-482d-975b-427fe3a61c42' and id_sub_kategori = 9 and nama_pilihan = 'Master Agentic AI: Core Principles & Real-World PC';
-- Coursera: https://www.coursera.org/professional-certificates/ibm-digital-marketing-and-growth-hacking
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = 'e075a4a4-33f8-4b17-a7be-7aab5986fca8' and id_sub_kategori = 9 and nama_pilihan = 'IBM Digital Marketing and Growth Hacking with GenAI';
-- Coursera: https://www.coursera.org/professional-certificates/desain-ux-google
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '6 months at 10 hours a week') where id_pilihan_katalog = 'fba74c66-7727-45bd-af96-8cbe0b18fd37' and id_sub_kategori = 9 and nama_pilihan = 'Desain UX Google';
-- Coursera: https://www.coursera.org/professional-certificates/unilever-digital-marketing-analyst
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = 'd0a86652-3d39-4b0b-a956-5b8e0d964d2e' and id_sub_kategori = 9 and nama_pilihan = 'Unilever Digital Marketing Analyst';
-- Coursera: https://www.coursera.org/professional-certificates/google-cybersecurity
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '6 months at 7 hours a week') where id_pilihan_katalog = 'c94cc252-150e-4081-88e9-3e1bf2b7a7d8' and id_sub_kategori = 9 and nama_pilihan = 'Google Cybersecurity';
-- Coursera: https://www.coursera.org/professional-certificates/ibm-product-manager
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months at 10 hours a week') where id_pilihan_katalog = 'e5b3849e-190d-4833-8c4f-b4548236a974' and id_sub_kategori = 9 and nama_pilihan = 'IBM Product Manager';
-- Coursera: https://www.coursera.org/professional-certificates/coursera-ux-design-toolkit
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = '1b3fc49e-cad0-423d-9ff4-35736cd3f1b3' and id_sub_kategori = 9 and nama_pilihan = 'Figma, Sketch & Miro for UX Design';
-- Coursera: https://www.coursera.org/professional-certificates/microsoft-it-support-specialist
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = 'a5139a1b-4dcb-41e2-8b5f-d7a135b74b38' and id_sub_kategori = 9 and nama_pilihan = 'Microsoft IT Support Specialist';
-- Coursera: https://www.coursera.org/professional-certificates/intuit-bookkeeping
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 weeks at 10 hours a week') where id_pilihan_katalog = '278a8cae-8329-4117-972a-7d8783f450ea' and id_sub_kategori = 9 and nama_pilihan = 'Intuit Academy Bookkeeping';
-- Coursera: https://www.coursera.org/professional-certificates/google-ux-design
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '6 months at 10 hours a week') where id_pilihan_katalog = 'f44c9767-ea71-45a2-9bff-db2228089a98' and id_sub_kategori = 9 and nama_pilihan = 'Google UX Design';
-- Coursera: https://www.coursera.org/professional-certificates/google-cloud-cybersecurity-certificate
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months at 10 hours a week') where id_pilihan_katalog = 'fe666eca-6233-4313-ae7d-9e3324187fc2' and id_sub_kategori = 9 and nama_pilihan = 'Google Cloud Cybersecurity';
-- Coursera: https://www.coursera.org/professional-certificates/sas-programming
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months at 10 hours a week') where id_pilihan_katalog = '701706fb-d0f8-4c20-b5c6-5b69c5e535ce' and id_sub_kategori = 9 and nama_pilihan = 'SAS Programmer';
-- Coursera: https://www.coursera.org/professional-certificates/microsoft-full-stack-developer
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '9 months') where id_pilihan_katalog = 'b9b7961a-1e5e-4874-aee7-60de018b2c54' and id_sub_kategori = 9 and nama_pilihan = 'Microsoft Full-Stack Developer';
-- Coursera: https://www.coursera.org/professional-certificates/microsoft-ai-product-manager
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months at 10 hours a week') where id_pilihan_katalog = 'd8526c09-7281-4d4b-9c47-23765e8d8cfe' and id_sub_kategori = 9 and nama_pilihan = 'Microsoft AI Product Manager';
-- Coursera: https://www.coursera.org/professional-certificates/microsoft-managing-ai-projects-with-microsoft
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = '795f5da4-b5c6-4254-ac14-638c266c29e2' and id_sub_kategori = 9 and nama_pilihan = 'Managing AI Projects with Microsoft';
-- Coursera: https://www.coursera.org/professional-certificates/gcp-cloud-architect
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '3f6bea79-230d-4019-bde8-d8892784a662' and id_sub_kategori = 9 and nama_pilihan = 'Preparing for Google Cloud Certification: Cloud Architect';
-- Coursera: https://www.coursera.org/professional-certificates/sas-advanced-programmer
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months at 10 hours a week') where id_pilihan_katalog = 'd522d099-610b-4481-ac46-921bd41b7303' and id_sub_kategori = 9 and nama_pilihan = 'SAS Advanced Programmer';
-- Coursera: https://www.coursera.org/professional-certificates/hrci-human-resources-professional
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = 'a5ba16ca-5396-4740-a7b5-c4c0a0af9b19' and id_sub_kategori = 9 and nama_pilihan = 'HRCI Professional in Human Resources';
-- Coursera: https://www.coursera.org/professional-certificates/cybersecurite-google
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '6 months at 7 hours a week') where id_pilihan_katalog = 'b0beecc5-50e2-412e-8c78-e5619ae184b3' and id_sub_kategori = 9 and nama_pilihan = 'Cybersécurité Google';
-- Coursera: https://www.coursera.org/professional-certificates/transformers-unleashed-master-the-architecture-powering-modern-ai
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months') where id_pilihan_katalog = 'ca230e62-f4ee-44be-a34b-bb867d61454d' and id_sub_kategori = 9 and nama_pilihan = 'Transformers Unleashed: Master the Architecture of Modern AI';
-- Coursera: https://www.coursera.org/professional-certificates/ibm-frontend-developer
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months') where id_pilihan_katalog = '91ed7e40-1234-42b3-94c7-1a4301aa9122' and id_sub_kategori = 9 and nama_pilihan = 'IBM Front-End Developer';
-- Coursera: https://www.coursera.org/professional-certificates/data-warehouse-engineering
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months') where id_pilihan_katalog = 'dbf44581-6cb5-4690-9452-5860cf565f79' and id_sub_kategori = 9 and nama_pilihan = 'IBM Data Warehouse Engineer';
-- Coursera: https://www.coursera.org/professional-certificates/google-digital-marketing-ecommerce-ua
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '6 months at 10 hours a week') where id_pilihan_katalog = 'a110b7a1-5cd1-4d73-9c26-132041d5c273' and id_sub_kategori = 9 and nama_pilihan = 'Цифровий маркетинг і електронна комерція від Google';
-- Coursera: https://www.coursera.org/professional-certificates/preparing-for-google-cloud-machine-learning-engineer-professional-certificate
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 weeks at 10 hours a week') where id_pilihan_katalog = 'caf8fa9e-0b9b-4eaf-80cf-7018b2a78995' and id_sub_kategori = 9 and nama_pilihan = 'Preparing for Google Cloud Certification: Machine Learning Engineer';
-- Coursera: https://www.coursera.org/specializations/siemsplunkhandonguide
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = '408feb0b-1f78-41e0-bfdc-0f886b34d3e2' and id_sub_kategori = 12 and nama_pilihan = 'SIEM Splunk Hands-On Guide';
-- Coursera: https://www.coursera.org/specializations/pearson-certified-ethical-hacker-ceh
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '64188bce-4367-476c-bd9d-e615cfe24d56' and id_sub_kategori = 12 and nama_pilihan = 'Ethical Hacking - Pearson Cert Prep';
-- Coursera: https://www.coursera.org/specializations/generative-ai-for-managers-and-decision-makers-certification
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = 'd4fda6a7-d884-4694-92d0-282a60e3b133' and id_sub_kategori = 12 and nama_pilihan = 'Generative AI for Managers and Decision Makers Certification';
-- Coursera: https://www.coursera.org/specializations/financialengineering
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = '369cd990-826e-4dad-8835-3cc2dc4d896c' and id_sub_kategori = 12 and nama_pilihan = 'Financial Engineering and Risk Management';
-- Coursera: https://www.coursera.org/specializations/cloud-engineering-foundations-mqcsa
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = 'd25367aa-156b-4b7f-b967-d29f983b974d' and id_sub_kategori = 12 and nama_pilihan = 'Cloud Engineering: Infrastructure, Virtualisation & Security';
-- Coursera: https://www.coursera.org/specializations/gcp-architecture-ko
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Korean', 'duration', '1 month') where id_pilihan_katalog = 'bb3e3b6c-405e-4328-b15f-6d5a80aab4f7' and id_sub_kategori = 12 and nama_pilihan = 'Architecting with Google Compute Engine 한국어';
-- Coursera: https://www.coursera.org/specializations/wiley-c-programming-for-dummies
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = 'cab0c36a-a702-4243-be64-f240b969972b' and id_sub_kategori = 12 and nama_pilihan = 'C Programming For Dummies';
-- Coursera: https://www.coursera.org/specializations/excel-para-negocios-from-intermediate-to-expert
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Spanish', 'duration', '3 months') where id_pilihan_katalog = '6e136c3a-e5b2-423c-b655-237022d78d0c' and id_sub_kategori = 12 and nama_pilihan = 'Excel para los negocios nivel avanzado';
-- Coursera: https://www.coursera.org/specializations/sage-social-research-methods
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '07fedca2-eb5f-483b-bc6c-7a35bc1ae15e' and id_sub_kategori = 12 and nama_pilihan = 'Social Research Methods';
-- Coursera: https://www.coursera.org/specializations/apply-advanced-spss-data-analytics-modeling
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '896d9071-845a-4389-bf85-e1b3003301c6' and id_sub_kategori = 12 and nama_pilihan = 'Apply Advanced SPSS Data Analytics & Modeling';
-- Coursera: https://www.coursera.org/specializations/no-code-ai-for-business-professionals
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = 'e465d534-1736-444e-95bc-e41c65f8ffcd' and id_sub_kategori = 12 and nama_pilihan = 'No-Code AI for Business Professionals';
-- Coursera: https://www.coursera.org/specializations/practical-javascript-from-scratch-to-react
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months') where id_pilihan_katalog = '30bf6a86-af31-454f-bdf5-79bc9f6947b5' and id_sub_kategori = 12 and nama_pilihan = 'Practical JavaScript: From Scratch to React';
-- Coursera: https://www.coursera.org/specializations/exam-prep-google-cloud-google-workspace-administrator-associate
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = '4fa79e3d-545e-4d47-ae61-3712e981e615' and id_sub_kategori = 12 and nama_pilihan = 'Exam Prep: Google Cloud Workspace Administrator Associate';
-- Coursera: https://www.coursera.org/specializations/packt-design-multi-agent-ai-systems-using-mcp-and-a2a
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '6f3a4eab-bc18-467f-9548-62fa99ced691' and id_sub_kategori = 12 and nama_pilihan = 'Design Multi-Agent AI Systems Using MCP and A2A';
-- Coursera: https://www.coursera.org/specializations/esports
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '00bdc9fe-afc5-4d4f-8f22-dbe7301dfc3b' and id_sub_kategori = 12 and nama_pilihan = 'Esports';
-- Coursera: https://www.coursera.org/specializations/people-analytics-with-ai-data-driven-hr-strategies-1
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = 'a9eead07-2a3c-4ccc-b39d-4d12eeb7d588' and id_sub_kategori = 12 and nama_pilihan = 'People Analytics with AI: Data-Driven HR Strategies';
-- Coursera: https://www.coursera.org/specializations/packt-data-structures-and-algorithms-the-complete-masterclass
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = 'b3856b57-8631-43f8-a194-eea949ed6b97' and id_sub_kategori = 12 and nama_pilihan = 'Data Structures and Algorithms: The Complete Masterclass';
-- Coursera: https://www.coursera.org/specializations/ai-systems-reliability-security
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '6bfef4b8-ae12-4715-83e4-54f8e14aeb5c' and id_sub_kategori = 12 and nama_pilihan = 'AI Systems Reliability & Security';
-- Coursera: https://www.coursera.org/specializations/interaction-design
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = '3ae1edcf-c401-4f69-961f-5151ecebbb37' and id_sub_kategori = 12 and nama_pilihan = 'Interaction Design';
-- Coursera: https://www.coursera.org/specializations/no-code-websites-learn-with-projects
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '106bde5f-2ec5-44a0-a90e-ebb25649aceb' and id_sub_kategori = 12 and nama_pilihan = 'No-Code Websites: Learn with Projects';
-- Coursera: https://www.coursera.org/specializations/value-based-care
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = 'f883aaf1-de64-45ef-ac53-2e91d2f0417f' and id_sub_kategori = 12 and nama_pilihan = 'Value-Based Care';
-- Coursera: https://www.coursera.org/specializations/women-in-leadership-intensive-learning-for-emerging-leaders
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '95c4f230-0ff7-4248-8ce6-72773856a779' and id_sub_kategori = 12 and nama_pilihan = 'Women in Leadership:Intensive Learning for Emerging Leaders';
-- Coursera: https://www.coursera.org/specializations/applied-sustainability-technical-managers
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months at 10 hours a week') where id_pilihan_katalog = '3acff418-5ad3-418e-812c-18f5053d6951' and id_sub_kategori = 12 and nama_pilihan = 'Applied Sustainability for Technical Managers';
-- Coursera: https://www.coursera.org/specializations/clinical-medical-assistant-fundamentals
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = 'd87fdb66-b260-4be8-854b-49d953ffeb29' and id_sub_kategori = 12 and nama_pilihan = 'Clinical Medical Assistant Fundamentals';
-- Coursera: https://www.coursera.org/specializations/brand-management-with-ai-strategy-to-execution
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = 'ce86fc78-1940-48e8-a769-8fde8e294baf' and id_sub_kategori = 12 and nama_pilihan = 'Brand Management with AI: Strategy to Execution';
-- Coursera: https://www.coursera.org/specializations/coaching-sales-professionals
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '3aec3b30-c322-4068-a7db-ec68774ba3bc' and id_sub_kategori = 12 and nama_pilihan = 'Coaching Sales Professionals';
-- Coursera: https://www.coursera.org/specializations/programming-unity-game-development
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = '5dcc7fd5-df3b-4647-b0c7-6d08ef61875e' and id_sub_kategori = 12 and nama_pilihan = 'C# Programming for Unity Game Development';
-- Coursera: https://www.coursera.org/specializations/packt-swiftui-bootcamp-hands-on-projects-for-ios-development
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '3a4159be-3dc8-48d0-a46b-7e6546596b12' and id_sub_kategori = 12 and nama_pilihan = 'SwiftUI Bootcamp- Hands-On Projects for iOS 26 Development';
-- Coursera: https://www.coursera.org/specializations/immunology
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months') where id_pilihan_katalog = 'd6a5ae5c-b958-4a24-938c-e85bb4923608' and id_sub_kategori = 12 and nama_pilihan = 'Fundamentals of Immunology';
-- Coursera: https://www.coursera.org/specializations/datascienceformarketing
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months') where id_pilihan_katalog = '80999f27-e4b8-4271-b764-c5c7591f4233' and id_sub_kategori = 12 and nama_pilihan = 'Data Science for Marketing';
-- Coursera: https://www.coursera.org/specializations/responsible-generative-ai
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = 'bdf0e32f-c296-47a3-8bdb-ffce62917b86' and id_sub_kategori = 12 and nama_pilihan = 'Responsible Generative AI';
-- Coursera: https://www.coursera.org/specializations/marketing-strategy-and-consumer-behavior
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '14d4c86d-51f7-4279-9699-04b557a5d677' and id_sub_kategori = 12 and nama_pilihan = 'Marketing Strategy and Consumer Behavior';
-- Coursera: https://www.coursera.org/specializations/building-and-working-with-relational-databases
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '3 months at 10 hours a week') where id_pilihan_katalog = 'afdcc212-138c-4340-9912-3be10e2fe2e1' and id_sub_kategori = 12 and nama_pilihan = 'Building and Working with Relational Databases';
-- Coursera: https://www.coursera.org/specializations/cro-excellence-leading-high-performance-sales-teams
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = 'a042202e-b8ff-448e-8d2a-351ed09421a7' and id_sub_kategori = 12 and nama_pilihan = 'CRO Excellence: Leading High-Performance Sales Teams';
-- Coursera: https://www.coursera.org/specializations/core-java-course
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '57b80e01-992f-4597-9642-564eaf5ba765' and id_sub_kategori = 12 and nama_pilihan = 'Core Java for Beginners';
-- Coursera: https://www.coursera.org/specializations/introduction-to-genetic-analysis
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = '8bdec1e3-ffea-4d8f-83f2-5e922c4cc64e' and id_sub_kategori = 12 and nama_pilihan = 'The Science of Genetic Analysis';
-- Coursera: https://www.coursera.org/specializations/technology-entrepreneurship
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 months at 7 hours a week') where id_pilihan_katalog = '9b0c4173-f43b-4624-81f3-47fa43dc600d' and id_sub_kategori = 12 and nama_pilihan = 'Technology Entrepreneurship';
-- Coursera: https://www.coursera.org/specializations/the-mental-health-clinician-and-ai
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '5e8b1c60-97df-485e-acf2-61f1f3764e4f' and id_sub_kategori = 12 and nama_pilihan = 'The Mental Health Clinician and AI';
-- Coursera: https://www.coursera.org/specializations/ai-powered-business-analysis-excel-kpis-and-genai
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '6f8c2c2d-e157-485f-83be-ac176a445577' and id_sub_kategori = 12 and nama_pilihan = 'AI-Powered Business Analysis: Excel, KPIs & GenAI';
-- Coursera: https://www.coursera.org/specializations/mobilityfutures
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = '0df27082-3f3b-4058-bfc3-d3de64ad54dc' and id_sub_kategori = 12 and nama_pilihan = 'Human Mobility in Future Cities';
-- Coursera: https://www.coursera.org/specializations/the-science-of-sales-behavioral-insights-and-psychology
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '64ed33f8-0310-4908-bf1d-ad9784d31269' and id_sub_kategori = 12 and nama_pilihan = 'The Science of Sales: Behavioral Insights and Psychology';
-- Coursera: https://www.coursera.org/specializations/american-history-through-baseball
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '1b89b548-72ff-4198-a56f-cff68e789996' and id_sub_kategori = 12 and nama_pilihan = 'American History Through Baseball';
-- Coursera: https://www.coursera.org/specializations/hadoop-big-data-foundations-mastery
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = '3bacdff6-81b7-4588-b128-9db0f36b6890' and id_sub_kategori = 12 and nama_pilihan = 'Hadoop & Big Data Foundations Mastery Course';
-- Coursera: https://www.coursera.org/specializations/autocad-mep-commercial-infrastructure-design
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = 'f61f95dc-22cb-4e62-bb03-7aeccfbe6132' and id_sub_kategori = 12 and nama_pilihan = 'AutoCAD MEP & Commercial Infrastructure Design';
-- Coursera: https://www.coursera.org/specializations/object-oriented-programming-s12n
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '4 weeks at 10 hours a week') where id_pilihan_katalog = 'f2755e1b-b7c6-4efd-96ca-ecac8a294b83' and id_sub_kategori = 12 and nama_pilihan = 'Object Oriented Programming';
-- Coursera: https://www.coursera.org/specializations/theentrepreneurialtoolkit
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '4993191e-e5f9-408f-8131-0191c3aa3b86' and id_sub_kategori = 12 and nama_pilihan = 'Strength Based Success for Leaders';
-- Coursera: https://www.coursera.org/specializations/exam-prep-az-400-microsoft-devops-engineer-expert
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '5 months') where id_pilihan_katalog = '75d0cf16-83be-42cd-83dd-e7a8c5d0d85e' and id_sub_kategori = 12 and nama_pilihan = 'Exam Prep AZ-400: Microsoft DevOps Engineer Expert';
-- Coursera: https://www.coursera.org/specializations/adapting-career-development
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '2 months') where id_pilihan_katalog = '74c3022f-7d61-4a30-95bc-310c7c5a9792' and id_sub_kategori = 12 and nama_pilihan = 'Adapting: Career Development';
-- Coursera: https://www.coursera.org/specializations/unreal-engine-blueprints-visual-scripting-for-games
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'English', 'duration', '1 month') where id_pilihan_katalog = '574d46d1-81ad-46cf-80ca-9a399d6c74c8' and id_sub_kategori = 12 and nama_pilihan = 'Unreal Engine Blueprints – Visual Scripting for Games';
-- Dicoding: https://www.dicoding.com/academies/86-memulai-pemrograman-dengan-python
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '469a4a44-cde1-4b53-b31b-085f1328e7e3' and id_sub_kategori = 8 and nama_pilihan = 'Memulai Pemrograman dengan Python';
-- Dicoding: https://www.dicoding.com/academies/335
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '8103a5e8-462b-46f6-8182-5241a62c77e6' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Dasar UX Design';
-- Dicoding: https://www.dicoding.com/academies/317-belajar-dasar-git-dengan-github
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = 'f8b211e0-3784-4aab-b216-ca4b7515d888' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Dasar Git dengan GitHub';
-- Dicoding: https://www.dicoding.com/academies/302
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '44955ada-187a-425a-a8ea-f5c1ac60b267' and id_sub_kategori = 8 and nama_pilihan = 'Pengenalan ke Logika Pemrograman (Programming Logic 101)';
-- Dicoding: https://www.dicoding.com/academies/256
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '05151c3b-abb7-4dad-b57d-d18c509e5f4f' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Dasar Pemrograman JavaScript';
-- Dicoding: https://www.dicoding.com/academies/237
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '65811a0b-f65c-4c82-82eb-1c75fb201c08' and id_sub_kategori = 8 and nama_pilihan = 'Memulai Dasar Pemrograman untuk Menjadi Pengembang Software';
-- Dicoding: https://www.dicoding.com/academies/600
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = 'd0c81a91-c4b2-4237-a5f5-ab5985e613ef' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Dasar Structured Query Language (SQL)';
-- Dicoding: https://www.dicoding.com/academies/615
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '5a770ff6-fe4a-4887-987d-d13cd5afab50' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Dasar Data Science';
-- Dicoding: https://www.dicoding.com/academies/177
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '8e881576-a5d3-4b2b-a31f-065db9fd7182' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Dasar Visualisasi Data';
-- Dicoding: https://www.dicoding.com/academies/867
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = 'b717a0da-6efc-45db-9e3d-510813df364e' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Penggunaan Generative AI';
-- Dicoding: https://www.dicoding.com/academies/902
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '44df9152-9b79-4625-8e90-47860805e6ac' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Penerapan Data Science dengan Microsoft Fabric';
-- Dicoding: https://www.dicoding.com/academies/163
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '3291bde5-1668-4fc6-b9e5-1ae5b4e988d8' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Fundamental Front-End Web Development';
-- Dicoding: https://www.dicoding.com/academies/708-belajar-fundamental-pemrosesan-data
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '1db3d2e2-ec3d-4918-acd2-5dda7a7c4a9b' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Fundamental Pemrosesan Data';
-- Dicoding: https://www.dicoding.com/academies/906
update public.catalog_options set atribut = coalesce(atribut, '{}'::jsonb) || jsonb_build_object('language', 'Indonesian') where id_pilihan_katalog = '84c4582f-63b8-44d4-a49c-1506091ade87' and id_sub_kategori = 8 and nama_pilihan = 'Belajar Analisis Data untuk Pemula';

commit;
