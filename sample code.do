
*比较优势数据，2006-2020*
**每年数值不一样**
***补充后
//有的股票代码缺乏省份数据，导致的比较优势数据缺失
use basic_information, clear
merge 1:1 stkcd year using 控制变量1990-2022, nogen keep(1 3)
gen TA_yiyuan = TA/10^8
bysort province year ind2012: egen prov_ind_assets_sum = total(TA_yiyuan)
gen numerator = prov_ind_assets_sum/GDP
bysort year ind2012: egen ind_assets_sum = total(TA_yiyuan)
bysort year: egen GDP_sum = sum(GDP)
gen denominator = ind_assets_sum/GDP_sum
gen asset_gdp_lq = numerator/denominator
duplicates drop ind2012 province year, force
gen asset_lq = 0
egen asset_lq_median = median(asset_gdp_lq)
replace asset_lq = 1 if asset_gdp_lq > asset_lq_median
keep year ind2012 province asset_gdp_lq asset_lq
save asset_lq, replace

***补充前
use location_province.dta, clear
rename PROVINCE province
keep year ind2012 province asset_gdp_lq sov_gdp_lq
save location_province.dta, replace

**考虑产业政策的影响，取每个产业政策出台第一年的数值**
**补充前
use location_province_start.dta, replace
**补充后
use asset_lq_start.dta, replace
rename asset_gdp_lq asset_gdp_lq_start
rename asset_lq asset_lq_start
save asset_lq_start.dta, replace

*产业政策数据*
use 中央产业政策匹配结果.dta, clear
drop stkcd 
rename 证券代码 stkcd
rename 是否为重点支持产业 cp_key
rename 政策态度是否为鼓励 cp_sup 
keep stkcd year cp_sup cp_key
save cp_pipixia, replace


use 省级产业政策匹配结果.dta, clear
drop stkcd 
rename 证券代码 stkcd
rename 政策态度是否为鼓励 pp_sup
rename 是否为重点支持产业 pp_key 
gen 所属行业 = 2 if !missing(所属行业大类)
replace 所属行业 =1 if 所属行业大类 == "第一产业"
replace 所属行业 =3 if 所属行业大类 == "第三产业"
drop 所属行业大类
rename 所属行业 所属行业大类
keep stkcd year pp_sup pp_key 所属行业大类
save pp_pipixia, replace

use pp_pipixia, replace
merge 1:1 stkcd year using cp_pipixia, nogen keep(1 3)
gen cp_pp_sup = 0
replace cp_pp_sup = 1 if pp_sup == 1 & cp_sup == 1
gen cp_pp_key = 0
replace cp_pp_key = 1 if pp_key == 1 & cp_key == 1
keep stkcd year cp_pp_sup cp_pp_key 所属行业大类
save cp_pp_pipixia, replace


*DID数据*
**DID不鼓励到鼓励**
use pp_sup_2016DID_4, replace
use pp_sup_2016DID_3, replace
use pp_sup_2011DID_4, replace
use pp_sup_2011DID_3, replace

**DID鼓励到重点鼓励**
use pp_key_2016DID_4, replace
use pp_key_2016DID_3, replace
use pp_key_2011DID_4, replace
use pp_key_2011DID_3, replace

local m_list "sup key"
local r_list "2011 2016"
local w_list "3 4"

foreach m of local m_list {
	foreach r of local r_list {
		foreach w of local w_list {
	preserve
use pp_`m'_`r'DID_`w', replace
drop if treat == 3
save pp_`m'_`r'DID_`w', replace
	restore
		}
	}
}
	

**DID鼓励到不鼓励**
use ad_pp_sup_2016DID_4, replace
use ad_pp_sup_2016DID_3, replace
use ad_pp_sup_2011DID_4, replace
use ad_pp_sup_2011DID_3, replace

**DID重点鼓励到鼓励**
use ad_pp_key_2016DID_4, replace
use ad_pp_key_2016DID_3, replace
use ad_pp_key_2011DID_4, replace
use ad_pp_key_2011DID_3, replace

local m_list "sup key"
local r_list "2011 2016"
local w_list "3 4"

foreach m of local m_list {
	foreach r of local r_list {
		foreach w of local w_list {
	preserve
use ad_pp_`m'_`r'DID_`w', replace
drop if treat == 2
save ad_pp_`m'_`r'DID_`w', replace
	restore
		}
	}
}



***regression***
use basic_information, clear
merge 1:1 stkcd year using 发明专利申请后续被引指标, nogen keep(1 3)
merge 1:1 stkcd year using 利用性或探索性专利指标, nogen keep(1 3)
merge 1:1 stkcd year using 申请专利知识宽度, nogen keep(1 3)
merge 1:1 stkcd year using 授权专利知识宽度, nogen keep(1 3)
merge 1:1 stkcd year using 创新持续性, nogen keep(1 3)
merge 1:1 stkcd year using 创新持续性1, nogen keep(1 3)
merge 1:1 stkcd year using innovation_input, nogen keep(1 3)
merge 1:1 stkcd year using patent_apply.dta, nogen keep(1 3)
merge 1:1 stkcd year using patent_grant_year.dta, nogen keep(1 3)
merge 1:1 stkcd year using 控制变量1990-2022, nogen keep(1 3)
merge 1:1 stkcd year using pp_pipixia, nogen keep(1 3)
//merge m:1 province year ind2012 using location_province_start, nogen keep(1 3)
merge m:1 province year ind2012 using asset_lq_start, nogen keep(1 3)
//删除B股数据
drop if Stktype_51 == "B":Stktype_51
//删除ST、PT企业
drop if IsST == "是":IsST
drop if IsPT == "是":IsPT

encode(ind2012), gen(ind)
*未提及则为不鼓励
replace pp_key = 0 if missing(pp_key)
replace pp_sup = 0 if missing(pp_sup)

*创新数据补充
replace invent_citations_5 = 0 if missing(invent_citations_5)
replace invent_citations_7 = 0 if missing(invent_citations_7)

replace apply = 0 if apply == .
replace Iapply = 0 if Iapply == .
replace IUapply = 0 if IUapply == .

replace grant = 0 if grant == .
replace Igrant = 0 if Igrant == .
replace IUgrant = 0 if IUgrant == .

replace RDPersonRatio = 0 if RDPersonRatio == .
replace RDSpendSumRatio = 0 if RDSpendSumRatio == .
replace RDInvestNetprofitRatio = 0 if RDInvestNetprofitRatio == .

*-----表1：基本统计量-------*
    local v "pp_key pp_sup asset_gdp_lq_start asset_lq_start exploitative_patent_ratio_80 exploratory_patent_ratio_80 invent_citations_5 invent_citations_7 apply_knowledge grant_knowledge OIP I_OIP IU_OIP RDPersonRatio RDSpendSumRatio RDInvestRatio RDInvestNetprofitRatio apply Iapply IUapply grant Igrant IUgrant Invgra_ay Utmgra_ay IU_ay roa cflow revenue_growth ave_tobin lev tangibility gdp_growth capital age" 
    local s "基本统计量_`g'"
    logout, save("`s'") excel replace: ///
            tabstat `v', stat(n mean sd p50 min max) f(%12.4f) c(s)  
			
//oip、iip、申请授权时间、专利知识广度、探索/延续性专利、资本化研发投入占当期净利润比例数据未补充

drop if missing(roa, cflow, revenue_growth, ave_tobin ,tangibility, capital, lev, gdp_growth, age)
global cv " roa cflow revenue_growth ave_tobin lev tangibility gdp_growth capital age"

gen asset_gdp_lq_start1 = asset_gdp_lq_start/10^3

*主回归*		
local g_list "apply Iapply IUapply grant Igrant IUgrant invent_citations_5 invent_citations_7 RDPersonRatio RDSpendSumRatio RDInvestNetprofitRatio"

local r_list "pp_sup pp_key"

foreach g of local g_list {
foreach r of local r_list {	
preserve
drop if missing(`g')
local v " `g' roa cflow revenue_growth ave_tobin lev tangibility gdp_growth capital age" 
  winsor2 `v' ,replace cut(1 99) 

encode province, gen(province1)

reg `g' c.`r'##c.asset_gdp_lq_start1 i.year i.ind i.province1, r	 
reg `g' c.`r'##c.asset_gdp_lq_start1 i.year i.ind i.province1 $cv  ,r
est store m1
outreg2 using " D:\论文\产业政策与创新\回归.xls"  ,append tstat drop(_* o*)  bdec(3) tdec(2) addstat(Adj R-squared, e(r2_a))

reg `g' c.`r'##c.asset_lq_start i.year i.ind i.province1, r	 
reg `g' c.`r'##c.asset_lq_start i.year i.ind i.province1 $cv  ,r
est store m1
outreg2 using " D:\论文\产业政策与创新\回归.xls"  ,append tstat drop(_* o*)  bdec(3) tdec(2) addstat(Adj R-squared, e(r2_a))

restore
}

}
