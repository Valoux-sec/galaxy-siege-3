package engine.achievements
{
   import engine.MDisplayObject;
   import engine.MSprite;
   import engine.MStage;
   import engine.system.stepTo;
   import flash.geom.Rectangle;
   
   public class MScrollLayer extends MSprite
   {
      
      public var visibleArea:Rectangle = new Rectangle(0,0,820,480);
      
      public var fullArea:Rectangle = new Rectangle(0,0,820,480);
      
      public var scrolling:Boolean = false;
      
      private var scrollToX:Number;
      
      private var scrollToY:Number;
      
      private var callAfterScroll:Function;
      
      public function MScrollLayer()
      {
         super();
      }
      
      override public function constructor() : void
      {
         scrolling = false;
      }
      
      override public function update() : void
      {
         if(visible_Global)
         {
            if(scrolling)
            {
               MStage.scrollX = stepTo(MStage.scrollX,(scrollToX - x) / 10,2);
               MStage.scrollY = stepTo(MStage.scrollY,(scrollToY - y) / 10,2);
               if(Math.abs(scrollToX - x) < 8 && Math.abs(scrollToY - y) < 8)
               {
                  if(callAfterScroll != null)
                  {
                     callAfterScroll();
                  }
                  scrolling = false;
               }
            }
            xSpeed = MStage.scrollX;
            ySpeed = MStage.scrollY;
            if(visibleArea.x - x < fullArea.x)
            {
               xSpeed += (fullArea.x - (visibleArea.x - x)) / -3;
               MStage.scrollX *= 0.6;
            }
            else if(visibleArea.right - x > fullArea.right)
            {
               xSpeed += (visibleArea.right - x - fullArea.right) / 3;
               MStage.scrollX *= 0.6;
            }
            if(visibleArea.y - y < fullArea.y)
            {
               ySpeed += (fullArea.y - (visibleArea.y - y)) / -3;
               MStage.scrollY *= 0.6;
            }
            else if(visibleArea.bottom - y > fullArea.bottom)
            {
               ySpeed += (visibleArea.bottom - y - fullArea.bottom) / 3;
               MStage.scrollY *= 0.6;
            }
         }
         else
         {
            xSpeed = 0;
            ySpeed = 0;
         }
      }
      
      public function scrollRight() : void
      {
         MStage.scrollX = -16;
      }
      
      public function scrollLeft() : void
      {
         MStage.scrollX = 16;
      }
      
      public function scrollDown() : void
      {
         MStage.scrollY = -16;
      }
      
      public function scrollUp() : void
      {
         MStage.scrollY = 16;
      }
      
      public function scrollTo(param1:*, param2:Function = null, param3:Boolean = false) : void
      {
         if(!param1)
         {
            scrolling = false;
            xSpeed = 0;
            ySpeed = 0;
            return;
         }
         if(param1 is String)
         {
            param1 = getChildrenByName(param1);
         }
         trace("scrollTO: " + param1.name);
         scrolling = true;
         scrollToX = 820 / 2 - (param1 as MDisplayObject).x;
         scrollToY = 480 / 2 - (param1 as MDisplayObject).y;
         if(scrollToX > -fullArea.left)
         {
            scrollToX = -fullArea.left;
         }
         else if(scrollToX < -(fullArea.right - visibleArea.width))
         {
            scrollToX = -(fullArea.right - visibleArea.width);
         }
         if(scrollToY > -fullArea.top)
         {
            scrollToY = -fullArea.top;
         }
         else if(scrollToY < -(fullArea.bottom - visibleArea.height))
         {
            scrollToY = -(fullArea.bottom - visibleArea.height);
         }
         if(param3)
         {
            x = scrollToX - 30;
            y = scrollToY - 30;
         }
         callAfterScroll = param2;
      }
   }
}

