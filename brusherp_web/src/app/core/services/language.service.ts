import { Injectable, signal } from '@angular/core';

export type BrushERPLanguage='en'|'hi';

@Injectable({providedIn:'root'})
export class LanguageService {
  readonly language=signal<BrushERPLanguage>(this.savedLanguage());
  private readonly translations:Record<string,{hi:string}>={
    'Dashboard':{hi:'डैशबोर्ड'},'Masters':{hi:'मास्टर'},'Inventory':{hi:'इन्वेंटरी'},
    'Purchases':{hi:'खरीद'},'Manufacturing':{hi:'उत्पादन'},'Packaging':{hi:'पैकेजिंग'},
    'Workforce':{hi:'कर्मचारी'},'Sales':{hi:'बिक्री'},'Finance & Reports':{hi:'वित्त और रिपोर्ट'},
    'Company & Branch':{hi:'कंपनी और शाखा'},'Raw Material Master':{hi:'कच्चा माल मास्टर'},
    'Finished Product Master':{hi:'तैयार माल मास्टर'},'Suppliers':{hi:'सप्लायर'},
    'Dealers & Customers':{hi:'डीलर और ग्राहक'},'Workers':{hi:'कर्मचारी'},
    'Chart of Accounts':{hi:'खाता सूची'},'Purchase Orders':{hi:'खरीद ऑर्डर'},
    'Production Orders':{hi:'उत्पादन ऑर्डर'},'Sales Invoices':{hi:'बिक्री इनवॉइस'},
    'Delivery & Dispatch':{hi:'डिलीवरी और डिस्पैच'},'GST':{hi:'जीएसटी'},'Reports':{hi:'रिपोर्ट'},
    'Notifications':{hi:'सूचनाएँ'},'Backup & Audit':{hi:'बैकअप और ऑडिट'}
  };

  setLanguage(language:BrushERPLanguage):void{
    this.language.set(language);
    localStorage.setItem('brusherp-language',language);
  }
  translate(text:string):string{
    return this.language()==='hi'?this.translations[text]?.hi??text:text;
  }
  private savedLanguage():BrushERPLanguage{
    return localStorage.getItem('brusherp-language')==='hi'?'hi':'en';
  }
}
